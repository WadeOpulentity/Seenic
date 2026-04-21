-- ============================================
-- Discover Rework Migration
-- Adds posts_by_category RPC for the Discover tab.
-- Run in Supabase SQL Editor.
-- ============================================

-- ============================================
-- RPC: posts_by_category
-- Ranks/filters posts matching any of the provided label patterns.
-- sort: 'trending' | 'nearby' | 'recent'
-- ============================================
CREATE OR REPLACE FUNCTION posts_by_category(
  patterns TEXT[],
  sort TEXT DEFAULT 'trending',
  user_lat DOUBLE PRECISION DEFAULT NULL,
  user_lng DOUBLE PRECISION DEFAULT NULL,
  max_results INT DEFAULT 30,
  page_offset INT DEFAULT 0
)
RETURNS SETOF public.posts AS $$
BEGIN
  IF sort = 'nearby' AND user_lat IS NOT NULL AND user_lng IS NOT NULL THEN
    RETURN QUERY
      SELECT p.*
      FROM public.posts p
      WHERE p.category_label IS NOT NULL
        AND EXISTS (
          SELECT 1 FROM unnest(patterns) AS pat
          WHERE LOWER(p.category_label) LIKE LOWER(pat)
        )
        AND p.coordinates IS NOT NULL
      ORDER BY ST_Distance(
        p.coordinates,
        ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::GEOGRAPHY
      ) ASC
      LIMIT max_results
      OFFSET page_offset;

  ELSIF sort = 'recent' THEN
    RETURN QUERY
      SELECT p.*
      FROM public.posts p
      WHERE p.category_label IS NOT NULL
        AND EXISTS (
          SELECT 1 FROM unnest(patterns) AS pat
          WHERE LOWER(p.category_label) LIKE LOWER(pat)
        )
      ORDER BY p.created_at DESC
      LIMIT max_results
      OFFSET page_offset;

  ELSE
    -- trending: engagement with age decay
    RETURN QUERY
      SELECT p.*
      FROM public.posts p
      WHERE p.category_label IS NOT NULL
        AND EXISTS (
          SELECT 1 FROM unnest(patterns) AS pat
          WHERE LOWER(p.category_label) LIKE LOWER(pat)
        )
      ORDER BY (
        (COALESCE(p.like_count, 0) * 1.0
         + COALESCE(p.save_count, 0) * 2.0
         + COALESCE(p.comment_count, 0) * 1.5)
        / POWER(
            EXTRACT(EPOCH FROM (NOW() - p.created_at)) / 86400.0 + 2.0,
            1.5
          )
      ) DESC,
      p.created_at DESC
      LIMIT max_results
      OFFSET page_offset;
  END IF;
END;
$$ LANGUAGE plpgsql STABLE;
