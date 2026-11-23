-- Migration 08: RLS policies for admin dashboard on reported_questions
ALTER TABLE public.reported_questions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow select on reported_questions" ON public.reported_questions;
CREATE POLICY "Allow select on reported_questions" 
ON public.reported_questions FOR SELECT 
USING (true);

DROP POLICY IF EXISTS "Allow update on reported_questions" ON public.reported_questions;
CREATE POLICY "Allow update on reported_questions" 
ON public.reported_questions FOR UPDATE 
USING (true)
WITH CHECK (true);

DROP POLICY IF EXISTS "Allow delete on reported_questions" ON public.reported_questions;
CREATE POLICY "Allow delete on reported_questions" 
ON public.reported_questions FOR DELETE 
USING (true);
