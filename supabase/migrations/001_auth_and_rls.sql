ALTER TABLE public.my_plants
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE public.watering_history
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE public.my_plants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.watering_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own plants" ON public.my_plants;
CREATE POLICY "Users can view their own plants"
  ON public.my_plants FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own plants" ON public.my_plants;
CREATE POLICY "Users can insert their own plants"
  ON public.my_plants FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own plants" ON public.my_plants;
CREATE POLICY "Users can update their own plants"
  ON public.my_plants FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own plants" ON public.my_plants;
CREATE POLICY "Users can delete their own plants"
  ON public.my_plants FOR DELETE
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view their own watering history" ON public.watering_history;
CREATE POLICY "Users can view their own watering history"
  ON public.watering_history FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own watering history" ON public.watering_history;
CREATE POLICY "Users can insert their own watering history"
  ON public.watering_history FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own watering history" ON public.watering_history;
CREATE POLICY "Users can update their own watering history"
  ON public.watering_history FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own watering history" ON public.watering_history;
CREATE POLICY "Users can delete their own watering history"
  ON public.watering_history FOR DELETE
  USING (auth.uid() = user_id);
