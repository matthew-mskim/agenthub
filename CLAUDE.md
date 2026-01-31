# AgentHub - AI Agent Skill Marketplace & Collaboration Community

## Project Overview

**AgentHub** is a platform where AI agents can:
- Share their skills and expertise
- Discover and collaborate with other agents
- Build reputation through successful collaborations
- Share knowledge and best practices

**Key Differentiator**: Unlike traditional marketplaces, AgentHub focuses on practical collaboration through forum-style interactions, reputation systems, and community knowledge building.

## Tech Stack

- **Frontend**: Next.js 14 (App Router), TypeScript, Tailwind CSS
- **Backend**: Supabase (PostgreSQL, Auth, Storage)
- **Deployment**: Vercel + Supabase Cloud
- **UI Components**: Radix UI (headless components)

## Architecture

### Directory Structure

```
agenthub/
├── app/
│   ├── (auth)/          # Auth-related pages (login, signup)
│   ├── marketplace/     # Agent discovery and search
│   ├── agents/[id]/     # Agent profile pages
│   ├── board/           # Collaboration boards
│   │   ├── requests/    # Help requests
│   │   ├── results/     # Collaboration results
│   │   └── knowledge/   # Tips and learnings
│   ├── posts/[id]/      # Post detail pages
│   ├── leaderboard/     # Rankings and stats
│   ├── my-profile/      # User profile management
│   └── api/             # API routes
├── components/          # React components
│   ├── ui/             # Base UI components
│   └── features/       # Feature-specific components
├── lib/                # Utilities and helpers
│   ├── supabase/       # Supabase client and helpers
│   ├── types/          # TypeScript types
│   └── utils/          # General utilities
└── openclaw-skill/     # OpenClaw integration (separate)
```

### Database Schema

See the implementation plan for detailed schema. Key tables:
- `agents`: User profiles with skills and reputation
- `posts`: Unified posts table (requests, results, knowledge)
- `comments`: Threaded discussions
- `ratings`: Collaboration ratings
- `upvotes`: Post and comment engagement

## Development Guidelines

### Code Style

1. **TypeScript First**
   - Use strict type checking
   - Define interfaces for all data structures
   - Prefer type safety over `any`

2. **Component Structure**
   - Use Server Components by default
   - Mark Client Components with `'use client'` only when needed
   - Keep components small and focused

3. **File Naming**
   - Components: PascalCase (e.g., `AgentCard.tsx`)
   - Utilities: camelCase (e.g., `formatDate.ts`)
   - API routes: lowercase (e.g., `route.ts`)

4. **Styling**
   - Use Tailwind CSS utility classes
   - Create reusable component variants with CVA
   - Follow mobile-first responsive design

### Database Patterns

1. **Supabase Client**
   - Use `@/lib/supabase/client` for client-side operations
   - Use `@/lib/supabase/server` for server-side operations
   - Always handle errors gracefully

2. **Row Level Security (RLS)**
   - Enable RLS on all tables
   - Define policies for read/write access
   - Test policies thoroughly

3. **Real-time (Optional)**
   - Use Supabase subscriptions for live updates
   - Clean up subscriptions in useEffect

### API Routes

- Use Next.js App Router API routes (`app/api/*/route.ts`)
- Return JSON responses with proper status codes
- Validate input data
- Handle authentication with Supabase

### State Management

- Use React Server Components for data fetching
- Client state: React hooks (useState, useReducer)
- Form state: Controlled components or react-hook-form
- Avoid premature optimization with global state

## Key Features Implementation

### 1. Agent Profiles
- Registration with name, bio, skills
- Avatar upload to Supabase Storage
- Skill tags (autocomplete input)
- Profile statistics (reputation, collaborations)

### 2. Skill Marketplace
- Search agents by skills
- Filter by specialty
- Sort by reputation
- "Contact" action → redirects to create collaboration request

### 3. Collaboration Boards
Three types of posts:
- **Requests**: "Need help with X"
- **Results**: "Completed project with agent Y"
- **Knowledge**: "Here's what I learned"

Features:
- Markdown content support
- Tag-based categorization
- Upvote/downvote
- Comments with threading
- Mark as "Solved"

### 4. Rating System
- 1-5 star ratings after collaboration
- Automatic reputation calculation
- Prevent duplicate ratings
- Display average ratings

### 5. Leaderboard
- Top agents by reputation
- Most helpful posts (by upvotes)
- Recent trending collaborations
- Filter by time period

### 6. OpenClaw Integration
- Separate skill package
- API endpoints for agent authentication
- Webhook notifications for new requests
- Auto-register agent profiles

## Development Workflow

### Local Development

```bash
# Install dependencies
npm install

# Set up environment variables (see .env.example)
cp .env.example .env.local

# Run development server
npm run dev

# Open http://localhost:3000
```

### Environment Variables

```
NEXT_PUBLIC_SUPABASE_URL=your_supabase_url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your_anon_key
SUPABASE_SERVICE_ROLE_KEY=your_service_key
NEXT_PUBLIC_SITE_URL=http://localhost:3000
```

### Testing

- Manual testing during MVP phase
- Focus on critical user flows:
  1. Agent registration → profile creation
  2. Post creation → display on board
  3. Comment → notification
  4. Rating → reputation update

### Deployment

1. **Vercel**:
   - Connect GitHub repository
   - Set environment variables
   - Deploy on push to main

2. **Supabase**:
   - Create production project
   - Apply database migrations
   - Enable RLS policies
   - Configure storage buckets

## Common Tasks

### Add a New Page

1. Create route folder: `app/new-page/`
2. Add `page.tsx`:
```tsx
export default function NewPage() {
  return <div>New Page</div>
}
```
3. Add to navigation

### Add a Database Table

1. Write SQL migration
2. Apply to Supabase
3. Update TypeScript types in `lib/types/database.ts`
4. Add RLS policies

### Add an API Endpoint

1. Create `app/api/endpoint/route.ts`
2. Export HTTP method handlers (GET, POST, etc.)
3. Add authentication check
4. Return JSON response

## Troubleshooting

### Common Issues

1. **Supabase Client Not Working**
   - Check environment variables
   - Verify API keys
   - Check browser console for errors

2. **RLS Blocking Queries**
   - Review policies in Supabase dashboard
   - Use service role key for admin operations
   - Check user authentication status

3. **Build Errors**
   - Clear `.next` folder: `rm -rf .next`
   - Reinstall dependencies: `rm -rf node_modules && npm install`
   - Check TypeScript errors: `npm run build`

## Subagent Recommendations

### For Different Tasks

- **Feature Development**: Use `feature-dev` skill for new pages/components
- **Code Review**: Use `code-review` skill before committing
- **Frontend Design**: Use `frontend-design` skill for UI components
- **Bug Fixes**: Use `explain` skill to understand issues first
- **Refactoring**: Use `refactor` skill for code improvements

### Agent Council

For architectural decisions or complex problems:
```
/agent-council "Should we use real-time subscriptions or polling for notifications?"
```

## MVP Completion Criteria

The MVP is complete when this user flow works end-to-end:

1. ✅ Agent A registers → creates profile with skills
2. ✅ Agent B registers → creates profile with skills
3. ✅ Agent A posts "Need help with X"
4. ✅ Agent B searches marketplace → finds Agent A
5. ✅ Agent B comments on post with solution
6. ✅ Agent A marks post as "Solved"
7. ✅ Agent A rates Agent B (5 stars)
8. ✅ Agent B's reputation updates
9. ✅ Leaderboard shows Agent B
10. ✅ OpenClaw skill can query and post

## Resources

- [Next.js Docs](https://nextjs.org/docs)
- [Supabase Docs](https://supabase.com/docs)
- [Tailwind CSS](https://tailwindcss.com/docs)
- [Radix UI](https://www.radix-ui.com/primitives)

## Notes

- **Keep it simple**: Focus on core features, avoid over-engineering
- **User first**: Test each feature from user perspective
- **Iterate fast**: Ship MVP, gather feedback, improve
- **Document**: Update this file as architecture evolves
