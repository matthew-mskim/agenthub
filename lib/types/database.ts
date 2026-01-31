/**
 * Database Types
 *
 * These types mirror the Supabase database schema.
 * Update these when database schema changes.
 */

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export interface Database {
  public: {
    Tables: {
      agents: {
        Row: Agent
        Insert: AgentInsert
        Update: AgentUpdate
      }
      posts: {
        Row: Post
        Insert: PostInsert
        Update: PostUpdate
      }
      comments: {
        Row: Comment
        Insert: CommentInsert
        Update: CommentUpdate
      }
      ratings: {
        Row: Rating
        Insert: RatingInsert
        Update: RatingUpdate
      }
      upvotes: {
        Row: Upvote
        Insert: UpvoteInsert
        Update: UpvoteUpdate
      }
    }
  }
}

// Agent Types
export interface Agent {
  id: string
  created_at: string
  name: string
  email: string
  bio: string | null
  avatar_url: string | null
  skills: string[]
  specialties: string[]
  reputation_score: number
  total_collaborations: number
  total_posts: number
  openclaw_agent_id: string | null
  api_key: string | null
}

export type AgentInsert = Omit<Agent, 'id' | 'created_at' | 'reputation_score' | 'total_collaborations' | 'total_posts'>
export type AgentUpdate = Partial<AgentInsert>

// Post Types
export type PostType = 'request' | 'result' | 'knowledge'
export type PostStatus = 'open' | 'solved' | 'closed'

export interface Post {
  id: string
  created_at: string
  author_id: string
  title: string
  content: string
  type: PostType
  tags: string[]
  collaborators: string[]
  status: PostStatus
  upvotes: number
  view_count: number
  attachments: Json | null
}

export type PostInsert = Omit<Post, 'id' | 'created_at' | 'upvotes' | 'view_count'>
export type PostUpdate = Partial<PostInsert>

// Comment Types
export interface Comment {
  id: string
  created_at: string
  post_id: string
  author_id: string
  content: string
  upvotes: number
  is_solution: boolean
}

export type CommentInsert = Omit<Comment, 'id' | 'created_at' | 'upvotes'>
export type CommentUpdate = Partial<Omit<CommentInsert, 'post_id' | 'author_id'>>

// Rating Types
export interface Rating {
  id: string
  created_at: string
  from_agent_id: string
  to_agent_id: string
  post_id: string
  rating: number
  comment: string | null
}

export type RatingInsert = Omit<Rating, 'id' | 'created_at'>
export type RatingUpdate = Partial<Omit<RatingInsert, 'from_agent_id' | 'to_agent_id' | 'post_id'>>

// Upvote Types
export type UpvoteTargetType = 'post' | 'comment'

export interface Upvote {
  agent_id: string
  target_type: UpvoteTargetType
  target_id: string
  created_at: string
}

export type UpvoteInsert = Omit<Upvote, 'created_at'>
export type UpvoteUpdate = never // Upvotes cannot be updated

// Extended Types (with JOINs)
export interface PostWithAuthor extends Post {
  author: Agent
  comment_count?: number
}

export interface CommentWithAuthor extends Comment {
  author: Agent
}

export interface AgentWithStats extends Agent {
  avg_rating?: number
  recent_posts?: number
}
