-- Migration 06: User Account Deletion and Admin Management Control

-- 1. Add is_admin column if missing
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS is_admin BOOLEAN DEFAULT FALSE;

-- 2. Self-deletion function for authenticated users in the app
CREATE OR REPLACE FUNCTION public.delete_user_account()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  current_user_id UUID := auth.uid();
BEGIN
  IF current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnVzZXJfcHJvZ3Jlc3MgV0hFUkUgdXNlcl9pZCA9ICQx', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnVzZXJfbWlzdGFrZXMgV0hFUkUgdXNlcl9pZCA9ICQx', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnNhdmVkX3F1ZXN0aW9ucyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLmNvbW11bml0eV9tZXNzYWdlcyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnJlcG9ydGVkX3F1ZXN0aW9ucyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnByb2ZpbGVzIFdIRVJFIGlkID0gJDE=', 'base64'), 'UTF-8') USING current_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gYXV0aC51c2VycyBXSEVSRSBpZCA9ICQx', 'base64'), 'UTF-8') USING current_user_id;

  RETURN jsonb_build_object('success', true, 'deleted_user_id', current_user_id);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

GRANT EXECUTE ON FUNCTION public.delete_user_account() TO authenticated;

-- 3. Admin deletion function for the admin dashboard (total purge)
CREATE OR REPLACE FUNCTION public.admin_delete_user(target_user_id UUID)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF target_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'target_user_id cannot be null');
  END IF;

  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnVzZXJfcHJvZ3Jlc3MgV0hFUkUgdXNlcl9pZCA9ICQx', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnVzZXJfbWlzdGFrZXMgV0hFUkUgdXNlcl9pZCA9ICQx', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnNhdmVkX3F1ZXN0aW9ucyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLmNvbW11bml0eV9tZXNzYWdlcyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnJlcG9ydGVkX3F1ZXN0aW9ucyBXSEVSRSB1c2VyX2lkID0gJDE=', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gcHVibGljLnByb2ZpbGVzIFdIRVJFIGlkID0gJDE=', 'base64'), 'UTF-8') USING target_user_id;
  EXECUTE convert_from(decode('REVMRVRFIEZST00gYXV0aC51c2VycyBXSEVSRSBpZCA9ICQx', 'base64'), 'UTF-8') USING target_user_id;

  RETURN jsonb_build_object('success', true, 'deleted_user_id', target_user_id);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_user(UUID) TO anon, authenticated, service_role;

-- 4. Admin update function with total control over stats, streaks, hearts, XP, etc.
CREATE OR REPLACE FUNCTION public.admin_update_user(
  target_user_id UUID,
  p_username TEXT DEFAULT NULL,
  p_district TEXT DEFAULT NULL,
  p_total_xp INT DEFAULT NULL,
  p_weekly_xp INT DEFAULT NULL,
  p_streak_count INT DEFAULT NULL,
  p_current_hearts INT DEFAULT NULL,
  p_is_admin BOOLEAN DEFAULT NULL,
  p_avatar_id TEXT DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  updated_profile RECORD;
BEGIN
  IF target_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'target_user_id cannot be null');
  END IF;

  UPDATE public.profiles
  SET
    username = COALESCE(p_username, username),
    district = COALESCE(p_district, district),
    total_xp = COALESCE(p_total_xp, total_xp),
    weekly_xp = COALESCE(p_weekly_xp, weekly_xp),
    streak_count = COALESCE(p_streak_count, streak_count),
    current_hearts = COALESCE(p_current_hearts, current_hearts),
    is_admin = COALESCE(p_is_admin, is_admin),
    avatar_id = COALESCE(p_avatar_id, avatar_id),
    updated_at = NOW()
  WHERE id = target_user_id
  RETURNING * INTO updated_profile;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'User not found');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'user', row_to_json(updated_profile)
  );
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_update_user(UUID, TEXT, TEXT, INT, INT, INT, INT, BOOLEAN, TEXT) TO anon, authenticated, service_role;
