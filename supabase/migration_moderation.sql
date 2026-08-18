-- ============================================
-- Moderation & Account Deletion Migration
-- Adds content reports, user blocks, and a self-service
-- account deletion RPC (App Store 1.2 / 5.1.1(v) compliance).
-- Run in Supabase SQL Editor.
-- ============================================

-- ============================================
-- 1. REPORTS (user-generated content flagging)
-- ============================================
CREATE TABLE IF NOT EXISTS public.reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  target_type TEXT NOT NULL CHECK (target_type IN ('post', 'comment', 'user', 'route')),
  post_id UUID REFERENCES public.posts(id) ON DELETE CASCADE,
  comment_id UUID REFERENCES public.comments(id) ON DELETE CASCADE,
  reported_user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  route_id UUID REFERENCES public.routes(id) ON DELETE CASCADE,
  reason TEXT NOT NULL CHECK (reason IN ('inappropriate', 'spam', 'harassment', 'misinformation', 'other')),
  details TEXT,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'reviewed', 'actioned')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports(status, created_at DESC);

ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS reports_insert ON public.reports;
CREATE POLICY reports_insert ON public.reports
  FOR INSERT WITH CHECK (auth.uid() = reporter_id);

DROP POLICY IF EXISTS reports_select ON public.reports;
CREATE POLICY reports_select ON public.reports
  FOR SELECT USING (auth.uid() = reporter_id);

-- ============================================
-- 2. BLOCKS (user-level blocking)
-- ============================================
CREATE TABLE IF NOT EXISTS public.blocks (
  blocker_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  blocked_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id != blocked_id)
);

CREATE INDEX IF NOT EXISTS idx_blocks_blocker ON public.blocks(blocker_id);

ALTER TABLE public.blocks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS blocks_select ON public.blocks;
CREATE POLICY blocks_select ON public.blocks
  FOR SELECT USING (auth.uid() = blocker_id);

DROP POLICY IF EXISTS blocks_insert ON public.blocks;
CREATE POLICY blocks_insert ON public.blocks
  FOR INSERT WITH CHECK (auth.uid() = blocker_id);

DROP POLICY IF EXISTS blocks_delete ON public.blocks;
CREATE POLICY blocks_delete ON public.blocks
  FOR DELETE USING (auth.uid() = blocker_id);

-- Blocking also severs any connection in both directions
CREATE OR REPLACE FUNCTION handle_block_severs_connection()
RETURNS TRIGGER AS $$
BEGIN
  DELETE FROM public.follows
  WHERE (follower_id = NEW.blocker_id AND following_id = NEW.blocked_id)
     OR (follower_id = NEW.blocked_id AND following_id = NEW.blocker_id);
  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trigger_block_severs_connection ON public.blocks;
CREATE TRIGGER trigger_block_severs_connection
AFTER INSERT ON public.blocks
FOR EACH ROW EXECUTE FUNCTION handle_block_severs_connection();

-- ============================================
-- 3. RPC: delete_account (self-service, cascades everywhere)
-- Deleting the auth.users row cascades to profiles, which
-- cascades to posts, likes, saves, comments, follows, routes, etc.
-- Storage objects (avatars/posts buckets) are orphaned but harmless;
-- clean up with a scheduled job if needed.
-- ============================================
CREATE OR REPLACE FUNCTION delete_account()
RETURNS VOID AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;
  DELETE FROM auth.users WHERE id = auth.uid();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, auth;

REVOKE EXECUTE ON FUNCTION delete_account() FROM anon;
GRANT EXECUTE ON FUNCTION delete_account() TO authenticated;

-- ============================================
-- 4. PATCH: route_saves needs an UPDATE policy so the app's
-- upsert (save-a-copy twice) doesn't fail on conflict.
-- ============================================
DROP POLICY IF EXISTS route_saves_update ON public.route_saves;
CREATE POLICY route_saves_update ON public.route_saves
  FOR UPDATE USING (auth.uid() = user_id);
