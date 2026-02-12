-- FIX SCRIPT FOR "record new has no field user_id" ON FOLLOWS TABLE

-- 1. Drop ALL existing triggers on 'follows' to ensure a clean slate.
DROP TRIGGER IF EXISTS on_follow_added ON public.follows;
DROP TRIGGER IF EXISTS on_follow_removed ON public.follows;
DROP TRIGGER IF EXISTS on_follow_notification ON public.follows;
DROP TRIGGER IF EXISTS on_metric_update ON public.follows;
DROP TRIGGER IF EXISTS handle_new_notification_trigger ON public.follows;

-- 2. Define/Repair the Counter Function (Update stats)
CREATE OR REPLACE FUNCTION public.handle_new_follow()
RETURNS TRIGGER AS $$
BEGIN
  -- Increment following count for the follower
  UPDATE public.profiles
  SET following = following + 1
  WHERE id = NEW.follower_id;

  -- Increment followers count for the person being followed
  UPDATE public.profiles
  SET followers = followers + 1
  WHERE id = NEW.following_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Define/Repair the Unfollow Function (Update stats)
CREATE OR REPLACE FUNCTION public.handle_unfollow()
RETURNS TRIGGER AS $$
BEGIN
  -- Decrement following count for the follower
  UPDATE public.profiles
  SET following = following - 1
  WHERE id = OLD.follower_id;

  -- Decrement followers count for the person being followed
  UPDATE public.profiles
  SET followers = followers - 1
  WHERE id = OLD.following_id;

  RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Define specific Notification Function (Avoids 'user_id' ambiguity completely)
CREATE OR REPLACE FUNCTION public.create_follow_notification_dedicated()
RETURNS TRIGGER AS $$
BEGIN
  -- Explicitly use NEW.following_id and NEW.follower_id
  INSERT INTO public.notifications (recipient_id, sender_id, type, content)
  VALUES (NEW.following_id, NEW.follower_id, 'follow', 'started following you');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 5. Re-attach Triggers
CREATE TRIGGER on_follow_added
  AFTER INSERT ON public.follows
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_follow();

CREATE TRIGGER on_follow_removed
  AFTER DELETE ON public.follows
  FOR EACH ROW EXECUTE PROCEDURE public.handle_unfollow();

CREATE TRIGGER on_follow_notification
  AFTER INSERT ON public.follows
  FOR EACH ROW EXECUTE PROCEDURE public.create_follow_notification_dedicated();

-- 6. Verification Message
DO $$
BEGIN
  RAISE NOTICE 'Follows table triggers have been successfully reset.';
END $$;
