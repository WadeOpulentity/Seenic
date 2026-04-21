-- ============================================
-- Connections (Friends) Migration
-- Converts the follows table into a LinkedIn-style mutual connection system
-- Run this in the Supabase SQL Editor
-- ============================================

-- 1. Add status + accepted_at columns to follows
ALTER TABLE public.follows
  ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'accepted'
    CHECK (status IN ('pending', 'accepted'));

ALTER TABLE public.follows
  ADD COLUMN IF NOT EXISTS accepted_at TIMESTAMPTZ;

-- Existing rows are grandfathered as accepted (preserves test data)
UPDATE public.follows
  SET status = 'accepted', accepted_at = created_at
  WHERE accepted_at IS NULL;

-- 2. Allow UPDATE on follows (needed to accept requests)
DROP POLICY IF EXISTS follows_update ON public.follows;
CREATE POLICY follows_update ON public.follows
  FOR UPDATE USING (auth.uid() = following_id);
-- Only the recipient (following_id) can update status (to accepted)

-- 3. Update follow counts trigger — only count accepted connections
CREATE OR REPLACE FUNCTION update_follow_counts()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.status = 'accepted' THEN
      UPDATE public.profiles SET following_count = following_count + 1 WHERE id = NEW.follower_id;
      UPDATE public.profiles SET follower_count = follower_count + 1 WHERE id = NEW.following_id;
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    -- If status flipped pending -> accepted, increment both
    IF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
      UPDATE public.profiles SET following_count = following_count + 1 WHERE id = NEW.follower_id;
      UPDATE public.profiles SET follower_count = follower_count + 1 WHERE id = NEW.following_id;
    END IF;
  ELSIF TG_OP = 'DELETE' THEN
    IF OLD.status = 'accepted' THEN
      UPDATE public.profiles SET following_count = following_count - 1 WHERE id = OLD.follower_id;
      UPDATE public.profiles SET follower_count = follower_count - 1 WHERE id = OLD.following_id;
    END IF;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_follow_counts ON public.follows;
CREATE TRIGGER trigger_follow_counts
AFTER INSERT OR UPDATE OR DELETE ON public.follows
FOR EACH ROW EXECUTE FUNCTION update_follow_counts();

-- 4. Expand notifications type CHECK to include new types
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_type_check;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_type_check
  CHECK (type IN ('like', 'comment', 'follow', 'mention', 'challenge', 'connection_request', 'connection_accepted'));

-- 5. Replace the follow notification trigger
CREATE OR REPLACE FUNCTION create_connection_notification()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.status = 'pending' THEN
      -- Incoming connection request notification
      INSERT INTO public.notifications (recipient_id, actor_id, type)
      VALUES (NEW.following_id, NEW.follower_id, 'connection_request');
    ELSIF NEW.status = 'accepted' THEN
      -- Pre-accepted rows (legacy/migrated)
      INSERT INTO public.notifications (recipient_id, actor_id, type)
      VALUES (NEW.following_id, NEW.follower_id, 'connection_accepted');
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
      -- Original requester gets the accepted notification
      INSERT INTO public.notifications (recipient_id, actor_id, type)
      VALUES (NEW.follower_id, NEW.following_id, 'connection_accepted');
    END IF;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_follow_notification ON public.follows;
CREATE TRIGGER trigger_connection_notification
AFTER INSERT OR UPDATE ON public.follows
FOR EACH ROW EXECUTE FUNCTION create_connection_notification();

-- 6. Helper: get mutual friends for a user (either side of the connection, accepted)
CREATE OR REPLACE FUNCTION friends_of(target_user UUID)
RETURNS SETOF public.profiles AS $$
  SELECT p.*
  FROM public.profiles p
  WHERE p.id IN (
    SELECT following_id FROM public.follows
    WHERE follower_id = target_user AND status = 'accepted'
    UNION
    SELECT follower_id FROM public.follows
    WHERE following_id = target_user AND status = 'accepted'
  );
$$ LANGUAGE sql STABLE;
