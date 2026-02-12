-- FIX RLS POLICIES FOR FOLLOWS TABLE

-- 1. Enable RLS (just in case)
ALTER TABLE public.follows ENABLE ROW LEVEL SECURITY;

-- 2. View Policy (Anyone can see who follows whom)
DROP POLICY IF EXISTS "Follows are viewable by everyone" ON public.follows;
CREATE POLICY "Follows are viewable by everyone" 
ON public.follows 
FOR SELECT 
USING ( true );

-- 3. Insert Policy (Only the follower can create the relationship)
DROP POLICY IF EXISTS "Users can follow others" ON public.follows;
CREATE POLICY "Users can follow others" 
ON public.follows 
FOR INSERT 
WITH CHECK ( auth.uid() = follower_id );

-- 4. Delete Policy (Only the follower can remove the relationship)
-- Note: You might want to allow the "following" user to remove a follower too (block/remove),
-- but per your request, this strictly allows only the follower to unfollow.
DROP POLICY IF EXISTS "Users can unfollow" ON public.follows;
CREATE POLICY "Users can unfollow" 
ON public.follows 
FOR DELETE 
USING ( auth.uid() = follower_id );

-- 5. Helper Function for Verification
DO $$
BEGIN
  RAISE NOTICE 'RLS policies for follows table have been updated.';
END $$;
