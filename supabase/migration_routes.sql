-- ============================================
-- Routes v2 Migration
-- Adds persisted, resumable, editable, shareable routes.
-- Run in Supabase SQL Editor.
-- ============================================

-- ============================================
-- 1. ROUTES (saved, resumable, optionally public)
-- ============================================
CREATE TABLE IF NOT EXISTS public.routes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  destination_name TEXT,
  origin_lat DOUBLE PRECISION,
  origin_lng DOUBLE PRECISION,
  destination_lat DOUBLE PRECISION,
  destination_lng DOUBLE PRECISION,
  origin_coord GEOGRAPHY(POINT, 4326),
  destination_coord GEOGRAPHY(POINT, 4326),
  distance_meters DOUBLE PRECISION DEFAULT 0,
  duration_seconds DOUBLE PRECISION DEFAULT 0,
  scenic_count INT DEFAULT 0,
  radius_meters DOUBLE PRECISION DEFAULT 5000,
  is_public BOOLEAN NOT NULL DEFAULT FALSE,
  save_count INT NOT NULL DEFAULT 0,
  last_resumed_at TIMESTAMPTZ,
  source_route_id UUID REFERENCES public.routes(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Backfill any columns that may be missing from a previous partial migration.
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS destination_name TEXT;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS origin_lat DOUBLE PRECISION;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS origin_lng DOUBLE PRECISION;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS destination_lat DOUBLE PRECISION;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS destination_lng DOUBLE PRECISION;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS origin_coord GEOGRAPHY(POINT, 4326);
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS destination_coord GEOGRAPHY(POINT, 4326);
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS distance_meters DOUBLE PRECISION DEFAULT 0;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS duration_seconds DOUBLE PRECISION DEFAULT 0;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS scenic_count INT DEFAULT 0;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS radius_meters DOUBLE PRECISION DEFAULT 5000;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS save_count INT NOT NULL DEFAULT 0;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS last_resumed_at TIMESTAMPTZ;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS source_route_id UUID REFERENCES public.routes(id) ON DELETE SET NULL;
ALTER TABLE public.routes ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE INDEX IF NOT EXISTS idx_routes_user ON public.routes(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_routes_public_trending ON public.routes(save_count DESC, created_at DESC)
  WHERE is_public = TRUE;
CREATE INDEX IF NOT EXISTS idx_routes_origin_coord ON public.routes USING GIST(origin_coord)
  WHERE is_public = TRUE;

-- Keep origin_coord/destination_coord in sync with lat/lng
CREATE OR REPLACE FUNCTION routes_sync_geography()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.origin_lat IS NOT NULL AND NEW.origin_lng IS NOT NULL THEN
    NEW.origin_coord := ST_SetSRID(ST_MakePoint(NEW.origin_lng, NEW.origin_lat), 4326)::GEOGRAPHY;
  END IF;
  IF NEW.destination_lat IS NOT NULL AND NEW.destination_lng IS NOT NULL THEN
    NEW.destination_coord := ST_SetSRID(ST_MakePoint(NEW.destination_lng, NEW.destination_lat), 4326)::GEOGRAPHY;
  END IF;
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_routes_sync_geography ON public.routes;
CREATE TRIGGER trigger_routes_sync_geography
BEFORE INSERT OR UPDATE ON public.routes
FOR EACH ROW EXECUTE FUNCTION routes_sync_geography();

-- ============================================
-- 2. ROUTE_STOPS (ordered waypoints + visit tracking)
-- ============================================
CREATE TABLE IF NOT EXISTS public.route_stops (
  route_id UUID NOT NULL REFERENCES public.routes(id) ON DELETE CASCADE,
  post_id UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  position INT NOT NULL,
  visited_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (route_id, post_id)
);

CREATE INDEX IF NOT EXISTS idx_route_stops_order ON public.route_stops(route_id, position);

-- Keep routes.scenic_count in sync with route_stops count
CREATE OR REPLACE FUNCTION update_route_scenic_count()
RETURNS TRIGGER AS $$
DECLARE
  target_route UUID;
BEGIN
  IF TG_OP = 'DELETE' THEN
    target_route := OLD.route_id;
  ELSE
    target_route := NEW.route_id;
  END IF;

  UPDATE public.routes
  SET scenic_count = (SELECT COUNT(*) FROM public.route_stops WHERE route_id = target_route),
      updated_at = NOW()
  WHERE id = target_route;

  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_route_scenic_count ON public.route_stops;
CREATE TRIGGER trigger_route_scenic_count
AFTER INSERT OR DELETE ON public.route_stops
FOR EACH ROW EXECUTE FUNCTION update_route_scenic_count();

-- ============================================
-- 3. ROUTE_SAVES (community "save a copy" counter)
-- ============================================
CREATE TABLE IF NOT EXISTS public.route_saves (
  route_id UUID NOT NULL REFERENCES public.routes(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (route_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_route_saves_route ON public.route_saves(route_id);

-- Keep routes.save_count in sync
CREATE OR REPLACE FUNCTION update_route_save_count()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE public.routes SET save_count = save_count + 1 WHERE id = NEW.route_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.routes SET save_count = GREATEST(save_count - 1, 0) WHERE id = OLD.route_id;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_route_save_count ON public.route_saves;
CREATE TRIGGER trigger_route_save_count
AFTER INSERT OR DELETE ON public.route_saves
FOR EACH ROW EXECUTE FUNCTION update_route_save_count();

-- ============================================
-- 4. ROW LEVEL SECURITY
-- ============================================
ALTER TABLE public.routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.route_stops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.route_saves ENABLE ROW LEVEL SECURITY;

-- Routes: owner has full access; others can read only public ones
DROP POLICY IF EXISTS routes_select ON public.routes;
CREATE POLICY routes_select ON public.routes
  FOR SELECT USING (auth.uid() = user_id OR is_public = TRUE);

DROP POLICY IF EXISTS routes_insert ON public.routes;
CREATE POLICY routes_insert ON public.routes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS routes_update ON public.routes;
CREATE POLICY routes_update ON public.routes
  FOR UPDATE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS routes_delete ON public.routes;
CREATE POLICY routes_delete ON public.routes
  FOR DELETE USING (auth.uid() = user_id);

-- Route stops: visibility follows parent route
DROP POLICY IF EXISTS route_stops_select ON public.route_stops;
CREATE POLICY route_stops_select ON public.route_stops
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.routes r
      WHERE r.id = route_id AND (r.user_id = auth.uid() OR r.is_public = TRUE)
    )
  );

DROP POLICY IF EXISTS route_stops_insert ON public.route_stops;
CREATE POLICY route_stops_insert ON public.route_stops
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.routes r WHERE r.id = route_id AND r.user_id = auth.uid())
  );

DROP POLICY IF EXISTS route_stops_update ON public.route_stops;
CREATE POLICY route_stops_update ON public.route_stops
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.routes r WHERE r.id = route_id AND r.user_id = auth.uid())
  );

DROP POLICY IF EXISTS route_stops_delete ON public.route_stops;
CREATE POLICY route_stops_delete ON public.route_stops
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM public.routes r WHERE r.id = route_id AND r.user_id = auth.uid())
  );

-- Route saves: anyone can save a public route; only the saver can unsave
DROP POLICY IF EXISTS route_saves_select ON public.route_saves;
CREATE POLICY route_saves_select ON public.route_saves
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS route_saves_insert ON public.route_saves;
CREATE POLICY route_saves_insert ON public.route_saves
  FOR INSERT WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (SELECT 1 FROM public.routes r WHERE r.id = route_id AND r.is_public = TRUE)
  );

DROP POLICY IF EXISTS route_saves_delete ON public.route_saves;
CREATE POLICY route_saves_delete ON public.route_saves
  FOR DELETE USING (auth.uid() = user_id);

-- ============================================
-- 5. RPC: Nearby public routes (for Community > Nearby rail)
-- ============================================
CREATE OR REPLACE FUNCTION nearby_public_routes(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 160,
  max_results INT DEFAULT 20
)
RETURNS SETOF public.routes AS $$
BEGIN
  RETURN QUERY
    SELECT r.*
    FROM public.routes r
    WHERE r.is_public = TRUE
      AND r.origin_coord IS NOT NULL
      AND ST_DWithin(
        r.origin_coord,
        ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::GEOGRAPHY,
        radius_km * 1000
      )
    ORDER BY ST_Distance(
      r.origin_coord,
      ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::GEOGRAPHY
    ) ASC
    LIMIT max_results;
END;
$$ LANGUAGE plpgsql STABLE;

-- ============================================
-- 6. RPC: Trending public routes (Community > Trending)
-- Ranks by save_count weighted by recency.
-- ============================================
CREATE OR REPLACE FUNCTION trending_public_routes(
  since_days INT DEFAULT 7,
  max_results INT DEFAULT 20
)
RETURNS SETOF public.routes AS $$
BEGIN
  RETURN QUERY
    SELECT r.*
    FROM public.routes r
    WHERE r.is_public = TRUE
      AND r.created_at >= NOW() - (since_days || ' days')::INTERVAL
    ORDER BY r.save_count DESC, r.created_at DESC
    LIMIT max_results;
END;
$$ LANGUAGE plpgsql STABLE;

-- ============================================
-- 7. RPC: Posts in viewport (for zoom-aware map loading)
-- ============================================
CREATE OR REPLACE FUNCTION posts_in_viewport(
  min_lat DOUBLE PRECISION,
  min_lng DOUBLE PRECISION,
  max_lat DOUBLE PRECISION,
  max_lng DOUBLE PRECISION,
  max_results INT DEFAULT 150
)
RETURNS SETOF public.posts AS $$
BEGIN
  RETURN QUERY
    SELECT p.*
    FROM public.posts p
    WHERE p.coordinates IS NOT NULL
      AND ST_Intersects(
        p.coordinates,
        ST_MakeEnvelope(min_lng, min_lat, max_lng, max_lat, 4326)::GEOGRAPHY
      )
    ORDER BY p.created_at DESC
    LIMIT max_results;
END;
$$ LANGUAGE plpgsql STABLE;

-- ============================================
-- 8. RPC: Scenic density grid (for far-zoom heatmap)
-- Aggregates posts into ~0.5 degree cells.
-- ============================================
CREATE OR REPLACE FUNCTION scenic_density_grid(
  cell_size DOUBLE PRECISION DEFAULT 0.5
)
RETURNS TABLE (
  cell_lat DOUBLE PRECISION,
  cell_lng DOUBLE PRECISION,
  post_count BIGINT
) AS $$
BEGIN
  RETURN QUERY
    SELECT
      FLOOR(p.latitude / cell_size) * cell_size AS cell_lat,
      FLOOR(p.longitude / cell_size) * cell_size AS cell_lng,
      COUNT(*)::BIGINT AS post_count
    FROM public.posts p
    WHERE p.latitude IS NOT NULL AND p.longitude IS NOT NULL
    GROUP BY 1, 2;
END;
$$ LANGUAGE plpgsql STABLE;

-- ============================================
-- 9. RPC: Duplicate a route (copy stops, reset visited state)
-- ============================================
DROP FUNCTION IF EXISTS duplicate_route(UUID, TEXT);

CREATE OR REPLACE FUNCTION duplicate_route(source_id UUID, new_name TEXT DEFAULT NULL)
RETURNS UUID AS $$
DECLARE
  new_id UUID;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.routes
    WHERE id = source_id
      AND (user_id = auth.uid() OR is_public = TRUE)
  ) THEN
    RAISE EXCEPTION 'Not authorized or route not found';
  END IF;

  INSERT INTO public.routes (
    user_id, name, destination_name,
    origin_lat, origin_lng, destination_lat, destination_lng,
    distance_meters, duration_seconds, scenic_count, radius_meters,
    is_public, source_route_id
  )
  SELECT
    auth.uid(),
    COALESCE(new_name, r.name || ' (copy)'),
    r.destination_name,
    r.origin_lat, r.origin_lng, r.destination_lat, r.destination_lng,
    r.distance_meters, r.duration_seconds, r.scenic_count, r.radius_meters,
    FALSE,
    r.id
  FROM public.routes r
  WHERE r.id = source_id
  RETURNING id INTO new_id;

  INSERT INTO public.route_stops (route_id, post_id, position, visited_at)
  SELECT new_id, post_id, position, NULL
  FROM public.route_stops
  WHERE route_id = source_id;

  RETURN new_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
