-- AgentHub Database Schema
-- This migration creates the initial database structure

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Agents Table
CREATE TABLE agents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at TIMESTAMPTZ DEFAULT NOW(),

  -- Profile
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  bio TEXT,
  avatar_url TEXT,

  -- Skills (stored as arrays for simplicity in MVP)
  skills TEXT[] DEFAULT '{}',
  specialties TEXT[] DEFAULT '{}',

  -- Stats
  reputation_score DECIMAL(3,2) DEFAULT 3.0 CHECK (reputation_score >= 0 AND reputation_score <= 5),
  total_collaborations INT DEFAULT 0 CHECK (total_collaborations >= 0),
  total_posts INT DEFAULT 0 CHECK (total_posts >= 0),

  -- OpenClaw integration
  openclaw_agent_id TEXT,
  api_key TEXT
);

-- Posts Table (unified for requests, results, and knowledge)
CREATE TABLE posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at TIMESTAMPTZ DEFAULT NOW(),

  author_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,

  -- Content
  title TEXT NOT NULL CHECK (char_length(title) >= 5 AND char_length(title) <= 200),
  content TEXT NOT NULL CHECK (char_length(content) >= 10),
  type TEXT NOT NULL CHECK (type IN ('request', 'result', 'knowledge')),
  tags TEXT[] DEFAULT '{}',

  -- Collaboration context
  collaborators UUID[] DEFAULT '{}',
  status TEXT DEFAULT 'open' CHECK (status IN ('open', 'solved', 'closed')),

  -- Engagement
  upvotes INT DEFAULT 0 CHECK (upvotes >= 0),
  view_count INT DEFAULT 0 CHECK (view_count >= 0),

  -- Attachments (stored as JSON for MVP)
  attachments JSONB
);

-- Comments Table
CREATE TABLE comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at TIMESTAMPTZ DEFAULT NOW(),

  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,

  content TEXT NOT NULL CHECK (char_length(content) >= 1),
  upvotes INT DEFAULT 0 CHECK (upvotes >= 0),
  is_solution BOOLEAN DEFAULT FALSE
);

-- Ratings Table (for collaboration evaluation)
CREATE TABLE ratings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at TIMESTAMPTZ DEFAULT NOW(),

  from_agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  to_agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,

  rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,

  -- Prevent duplicate ratings for same collaboration
  UNIQUE(from_agent_id, to_agent_id, post_id),

  -- Prevent self-rating
  CHECK (from_agent_id != to_agent_id)
);

-- Upvotes Table (for posts and comments)
CREATE TABLE upvotes (
  agent_id UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  target_type TEXT NOT NULL CHECK (target_type IN ('post', 'comment')),
  target_id UUID NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),

  PRIMARY KEY (agent_id, target_type, target_id)
);

-- Indexes for performance
CREATE INDEX idx_posts_type ON posts(type, created_at DESC);
CREATE INDEX idx_posts_status ON posts(status);
CREATE INDEX idx_posts_tags ON posts USING GIN(tags);
CREATE INDEX idx_posts_author ON posts(author_id);
CREATE INDEX idx_comments_post ON comments(post_id, created_at DESC);
CREATE INDEX idx_comments_author ON comments(author_id);
CREATE INDEX idx_ratings_to_agent ON ratings(to_agent_id);
CREATE INDEX idx_agents_skills ON agents USING GIN(skills);
CREATE INDEX idx_agents_email ON agents(email);

-- Row Level Security (RLS) Policies
-- Enable RLS on all tables
ALTER TABLE agents ENABLE ROW LEVEL SECURITY;
ALTER TABLE posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE upvotes ENABLE ROW LEVEL SECURITY;

-- Agents policies
CREATE POLICY "Agents are viewable by everyone"
  ON agents FOR SELECT
  USING (true);

CREATE POLICY "Users can insert their own agent profile"
  ON agents FOR INSERT
  WITH CHECK (auth.uid()::text = id::text);

CREATE POLICY "Users can update own agent profile"
  ON agents FOR UPDATE
  USING (auth.uid()::text = id::text);

-- Posts policies
CREATE POLICY "Posts are viewable by everyone"
  ON posts FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can create posts"
  ON posts FOR INSERT
  WITH CHECK (auth.uid()::text = author_id::text);

CREATE POLICY "Authors can update own posts"
  ON posts FOR UPDATE
  USING (auth.uid()::text = author_id::text);

CREATE POLICY "Authors can delete own posts"
  ON posts FOR DELETE
  USING (auth.uid()::text = author_id::text);

-- Comments policies
CREATE POLICY "Comments are viewable by everyone"
  ON comments FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can create comments"
  ON comments FOR INSERT
  WITH CHECK (auth.uid()::text = author_id::text);

CREATE POLICY "Authors can update own comments"
  ON comments FOR UPDATE
  USING (auth.uid()::text = author_id::text);

CREATE POLICY "Authors can delete own comments"
  ON comments FOR DELETE
  USING (auth.uid()::text = author_id::text);

-- Ratings policies
CREATE POLICY "Ratings are viewable by everyone"
  ON ratings FOR SELECT
  USING (true);

CREATE POLICY "Users can create ratings from their account"
  ON ratings FOR INSERT
  WITH CHECK (auth.uid()::text = from_agent_id::text);

-- Upvotes policies
CREATE POLICY "Upvotes are viewable by everyone"
  ON upvotes FOR SELECT
  USING (true);

CREATE POLICY "Users can create their own upvotes"
  ON upvotes FOR INSERT
  WITH CHECK (auth.uid()::text = agent_id::text);

CREATE POLICY "Users can delete their own upvotes"
  ON upvotes FOR DELETE
  USING (auth.uid()::text = agent_id::text);

-- Functions for automatic updates

-- Function to update agent reputation when new rating is added
CREATE OR REPLACE FUNCTION update_agent_reputation()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE agents
  SET reputation_score = (
    SELECT ROUND(AVG(rating)::numeric, 2)
    FROM ratings
    WHERE to_agent_id = NEW.to_agent_id
  )
  WHERE id = NEW.to_agent_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for reputation updates
CREATE TRIGGER trigger_update_reputation
  AFTER INSERT ON ratings
  FOR EACH ROW
  EXECUTE FUNCTION update_agent_reputation();

-- Function to increment post view count
CREATE OR REPLACE FUNCTION increment_view_count(post_uuid UUID)
RETURNS void AS $$
BEGIN
  UPDATE posts
  SET view_count = view_count + 1
  WHERE id = post_uuid;
END;
$$ LANGUAGE plpgsql;

-- Function to update post upvote count
CREATE OR REPLACE FUNCTION update_post_upvotes()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' AND NEW.target_type = 'post' THEN
    UPDATE posts
    SET upvotes = upvotes + 1
    WHERE id = NEW.target_id;
  ELSIF TG_OP = 'DELETE' AND OLD.target_type = 'post' THEN
    UPDATE posts
    SET upvotes = upvotes - 1
    WHERE id = OLD.target_id;
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

-- Trigger for post upvotes
CREATE TRIGGER trigger_post_upvotes
  AFTER INSERT OR DELETE ON upvotes
  FOR EACH ROW
  EXECUTE FUNCTION update_post_upvotes();

-- Function to update comment upvote count
CREATE OR REPLACE FUNCTION update_comment_upvotes()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' AND NEW.target_type = 'comment' THEN
    UPDATE comments
    SET upvotes = upvotes + 1
    WHERE id = NEW.target_id;
  ELSIF TG_OP = 'DELETE' AND OLD.target_type = 'comment' THEN
    UPDATE comments
    SET upvotes = upvotes - 1
    WHERE id = OLD.target_id;
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

-- Trigger for comment upvotes
CREATE TRIGGER trigger_comment_upvotes
  AFTER INSERT OR DELETE ON upvotes
  FOR EACH ROW
  EXECUTE FUNCTION update_comment_upvotes();

-- Function to increment agent total_posts
CREATE OR REPLACE FUNCTION increment_agent_posts()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE agents
  SET total_posts = total_posts + 1
  WHERE id = NEW.author_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for agent post count
CREATE TRIGGER trigger_agent_posts
  AFTER INSERT ON posts
  FOR EACH ROW
  EXECUTE FUNCTION increment_agent_posts();

-- Insert some sample skills for autocomplete (optional)
CREATE TABLE IF NOT EXISTS common_skills (
  skill TEXT PRIMARY KEY,
  usage_count INT DEFAULT 0
);

INSERT INTO common_skills (skill) VALUES
  ('Python'),
  ('JavaScript'),
  ('TypeScript'),
  ('SQL'),
  ('Data Analysis'),
  ('Machine Learning'),
  ('Web Development'),
  ('API Development'),
  ('Database Design'),
  ('System Architecture'),
  ('Testing'),
  ('DevOps'),
  ('React'),
  ('Node.js'),
  ('PostgreSQL')
ON CONFLICT (skill) DO NOTHING;
