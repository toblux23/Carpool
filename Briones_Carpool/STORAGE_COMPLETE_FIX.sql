-- ============================================
-- COMPLETE STORAGE FIX FOR PROFILES BUCKET
-- Run this step by step in Supabase SQL Editor
-- ============================================

-- STEP 1: Check if bucket exists
SELECT * FROM storage.buckets WHERE id = 'profiles';

-- If the above returns nothing, create the bucket:
-- (You can also do this in the Supabase UI: Storage → New Bucket)
INSERT INTO storage.buckets (id, name, public)
VALUES ('profiles', 'profiles', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- STEP 2: Remove ALL existing policies on storage.objects
DO $$ 
DECLARE 
    r RECORD;
BEGIN
    FOR r IN (SELECT policyname FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects') 
    LOOP
        EXECUTE 'DROP POLICY IF EXISTS "' || r.policyname || '" ON storage.objects';
    END LOOP;
END $$;

-- STEP 3: Create fresh policies
CREATE POLICY "Allow authenticated uploads to profiles bucket"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'profiles');

CREATE POLICY "Allow public to read profiles bucket"
ON storage.objects
FOR SELECT
TO public
USING (bucket_id = 'profiles');

CREATE POLICY "Allow authenticated users to update own files"
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'profiles' AND owner = auth.uid()::text);

CREATE POLICY "Allow authenticated users to delete own files"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'profiles' AND owner = auth.uid()::text);

-- STEP 4: Verify policies
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies 
WHERE schemaname = 'storage' 
AND tablename = 'objects'
ORDER BY policyname;
