-- Migration 05: Secure Curriculum & Weekly Tests RLS
-- Fixes critical vulnerability where any anon user could delete or update questions/curriculum.
-- 1. Everyone (public/cadets) can SELECT (read) curriculum & weekly tests.
-- 2. ONLY authenticated admins can INSERT, UPDATE, or DELETE.

DO $$
BEGIN
  -- ==========================================
  -- 1. QUESTIONS TABLE
  -- ==========================================
  ALTER TABLE public.questions ENABLE ROW LEVEL SECURITY;

  -- Drop dangerous permissive policies
  DROP POLICY IF EXISTS "Enable insert for all users" ON public.questions;
  DROP POLICY IF EXISTS "Enable update for all users" ON public.questions;
  DROP POLICY IF EXISTS "Enable delete for all users" ON public.questions;
  DROP POLICY IF EXISTS "Enable read access for all users" ON public.questions;
  DROP POLICY IF EXISTS "Questions are viewable by everyone" ON public.questions;

  -- Safe SELECT: Public read
  CREATE POLICY "Questions are viewable by everyone"
  ON public.questions FOR SELECT
  USING (TRUE);

  -- Safe Mutations: Admin only
  CREATE POLICY "Admin full access on questions"
  ON public.questions FOR ALL
  TO authenticated
  USING (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  )
  WITH CHECK (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  );

  -- ==========================================
  -- 2. UNITS TABLE
  -- ==========================================
  ALTER TABLE public.units ENABLE ROW LEVEL SECURITY;

  DROP POLICY IF EXISTS "Enable insert for all users" ON public.units;
  DROP POLICY IF EXISTS "Enable update for all users" ON public.units;
  DROP POLICY IF EXISTS "Enable delete for all users" ON public.units;
  DROP POLICY IF EXISTS "Units are viewable by everyone" ON public.units;

  CREATE POLICY "Units are viewable by everyone"
  ON public.units FOR SELECT
  USING (TRUE);

  CREATE POLICY "Admin full access on units"
  ON public.units FOR ALL
  TO authenticated
  USING (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  )
  WITH CHECK (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  );

  -- ==========================================
  -- 3. NODES TABLE
  -- ==========================================
  ALTER TABLE public.nodes ENABLE ROW LEVEL SECURITY;

  DROP POLICY IF EXISTS "Enable insert for all users" ON public.nodes;
  DROP POLICY IF EXISTS "Enable update for all users" ON public.nodes;
  DROP POLICY IF EXISTS "Enable delete for all users" ON public.nodes;
  DROP POLICY IF EXISTS "Nodes are viewable by everyone" ON public.nodes;

  CREATE POLICY "Nodes are viewable by everyone"
  ON public.nodes FOR SELECT
  USING (TRUE);

  CREATE POLICY "Admin full access on nodes"
  ON public.nodes FOR ALL
  TO authenticated
  USING (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  )
  WITH CHECK (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  );

  -- ==========================================
  -- 4. LESSONS TABLE
  -- ==========================================
  ALTER TABLE public.lessons ENABLE ROW LEVEL SECURITY;

  DROP POLICY IF EXISTS "Enable insert for all users" ON public.lessons;
  DROP POLICY IF EXISTS "Enable update for all users" ON public.lessons;
  DROP POLICY IF EXISTS "Enable delete for all users" ON public.lessons;
  DROP POLICY IF EXISTS "Lessons are viewable by everyone" ON public.lessons;

  CREATE POLICY "Lessons are viewable by everyone"
  ON public.lessons FOR SELECT
  USING (TRUE);

  CREATE POLICY "Admin full access on lessons"
  ON public.lessons FOR ALL
  TO authenticated
  USING (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  )
  WITH CHECK (
    auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
    OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
  );

  -- ==========================================
  -- 5. WEEKLY TESTS TABLE
  -- ==========================================
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'weekly_tests' AND table_schema = 'public') THEN
    ALTER TABLE public.weekly_tests ENABLE ROW LEVEL SECURITY;

    DROP POLICY IF EXISTS "Enable insert for weekly_tests" ON public.weekly_tests;
    DROP POLICY IF EXISTS "Enable update for weekly_tests" ON public.weekly_tests;
    DROP POLICY IF EXISTS "Enable delete for weekly_tests" ON public.weekly_tests;
    DROP POLICY IF EXISTS "Weekly tests are viewable by everyone" ON public.weekly_tests;

    CREATE POLICY "Weekly tests are viewable by everyone"
    ON public.weekly_tests FOR SELECT
    USING (TRUE);

    CREATE POLICY "Admin full access on weekly_tests"
    ON public.weekly_tests FOR ALL
    TO authenticated
    USING (
      auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
      OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
    )
    WITH CHECK (
      auth.jwt() ->> 'email' IN ('sauravahire15@gmail.com', 'sauavahire15@gmail.com')
      OR (auth.jwt() -> 'app_metadata' ->> 'is_admin')::boolean = true
    );
  END IF;

END $$;
