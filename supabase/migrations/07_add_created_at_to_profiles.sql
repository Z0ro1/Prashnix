-- Migration 07: Add created_at to profiles if missing
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ DEFAULT NOW();
UPDATE public.profiles SET created_at = COALESCE(updated_at, NOW()) WHERE created_at IS NULL;
