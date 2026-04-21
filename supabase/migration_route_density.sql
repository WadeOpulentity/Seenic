-- Adds density tier to routes (light / scenic / epic).
-- Safe to run multiple times.

ALTER TABLE public.routes
  ADD COLUMN IF NOT EXISTS density_tier TEXT
    CHECK (density_tier IN ('light', 'scenic', 'epic'));

COMMENT ON COLUMN public.routes.density_tier IS
  'User-selected density of scenic stops along the route: light (~4), scenic (~8), epic (~15).';
