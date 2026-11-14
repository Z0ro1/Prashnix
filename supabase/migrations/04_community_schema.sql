-- ==============================================================================
-- Phase 5: Community Schema (Live 30-min Chat, Images, Notices, Announcements)
-- ==============================================================================

-- 1. Ephemeral Global Community Messages (Only visible for 30 minutes)
CREATE TABLE IF NOT EXISTS public.community_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID,
  username TEXT NOT NULL DEFAULT 'स्पर्धक',
  avatar_url TEXT,
  league_tier TEXT DEFAULT 'bronze',
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT message_length_check CHECK (char_length(trim(message)) > 0 AND char_length(message) <= 300)
);

-- Index for querying recent messages within the last 30 minutes
CREATE INDEX IF NOT EXISTS idx_community_messages_created_at 
ON public.community_messages(created_at DESC);

-- Enable RLS
ALTER TABLE public.community_messages ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to avoid duplicates
DROP POLICY IF EXISTS "Public can view community messages" ON public.community_messages;
DROP POLICY IF EXISTS "Enable insert for community_messages" ON public.community_messages;
DROP POLICY IF EXISTS "Enable delete for community_messages" ON public.community_messages;

-- Anyone can read messages
CREATE POLICY "Public can view community messages"
ON public.community_messages FOR SELECT
USING ( TRUE );

-- Anyone authenticated (or anonymous with app key) can send messages
CREATE POLICY "Enable insert for community_messages"
ON public.community_messages FOR INSERT
WITH CHECK ( TRUE );

-- Admin can delete messages for moderation
CREATE POLICY "Enable delete for community_messages"
ON public.community_messages FOR DELETE
USING ( TRUE );


-- 2. Community Items (Images, Notices, Announcements, Study Tips)
CREATE TABLE IF NOT EXISTS public.community_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL CHECK (type IN ('image', 'notice', 'announcement', 'study_tip')),
  title TEXT NOT NULL,
  content TEXT DEFAULT '',
  image_url TEXT,
  badge_tag TEXT DEFAULT 'नवीन',
  action_url TEXT,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes for fast querying
CREATE INDEX IF NOT EXISTS idx_community_items_type_active 
ON public.community_items(type, is_active, is_pinned DESC, created_at DESC);

-- Enable RLS
ALTER TABLE public.community_items ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to avoid duplicates
DROP POLICY IF EXISTS "Public can view active community items" ON public.community_items;
DROP POLICY IF EXISTS "Enable insert for community_items" ON public.community_items;
DROP POLICY IF EXISTS "Enable update for community_items" ON public.community_items;
DROP POLICY IF EXISTS "Enable delete for community_items" ON public.community_items;

-- Anyone can view active community items
CREATE POLICY "Public can view active community items"
ON public.community_items FOR SELECT
USING ( TRUE );

-- Insert allowed for admin dashboard
CREATE POLICY "Enable insert for community_items"
ON public.community_items FOR INSERT
WITH CHECK ( TRUE );

-- Update allowed for admin dashboard
CREATE POLICY "Enable update for community_items"
ON public.community_items FOR UPDATE
USING ( TRUE )
WITH CHECK ( TRUE );

-- Delete allowed for admin dashboard
CREATE POLICY "Enable delete for community_items"
ON public.community_items FOR DELETE
USING ( TRUE );


-- 3. Enable Realtime Replication for community_messages, community_items, and profiles
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables 
    WHERE pubname = 'supabase_realtime' 
    AND schemaname = 'public' 
    AND tablename = 'community_messages'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.community_messages;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables 
    WHERE pubname = 'supabase_realtime' 
    AND schemaname = 'public' 
    AND tablename = 'community_items'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.community_items;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables 
    WHERE pubname = 'supabase_realtime' 
    AND schemaname = 'public' 
    AND tablename = 'profiles'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
  END IF;
EXCEPTION
  WHEN undefined_object THEN
    NULL;
END $$;

-- 4. User Profile Likes & Cheers
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS likes_count INT DEFAULT 0;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS cheers_count INT DEFAULT 0;

-- RPC to atomically increment/decrement likes
CREATE OR REPLACE FUNCTION public.increment_user_likes(target_user_id UUID, increment_val INT)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  new_count INT;
BEGIN
  UPDATE public.profiles
  SET likes_count = GREATEST(0, COALESCE(likes_count, 0) + increment_val)
  WHERE id = target_user_id
  RETURNING likes_count INTO new_count;

  RETURN new_count;
END;
$$;

-- RPC to atomically increment cheers
CREATE OR REPLACE FUNCTION public.increment_user_cheers(target_user_id UUID)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  new_count INT;
BEGIN
  UPDATE public.profiles
  SET cheers_count = COALESCE(cheers_count, 0) + 1
  WHERE id = target_user_id
  RETURNING cheers_count INTO new_count;

  RETURN new_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.increment_user_likes(UUID, INT) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.increment_user_cheers(UUID) TO anon, authenticated, service_role;

