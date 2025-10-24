-- ============================================
-- COMPLETE FIX - ALL RLS POLICIES
-- Run this ENTIRE script in Supabase SQL Editor
-- ============================================

-- ============================================
-- PART 1: FIX USERS TABLE POLICIES
-- ============================================

-- Drop all existing policies on users table
DROP POLICY IF EXISTS "Users can insert own profile" ON users;
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Enable insert for authenticated users" ON users;
DROP POLICY IF EXISTS "Enable select for users based on user_id" ON users;
DROP POLICY IF EXISTS "Enable update for users based on user_id" ON users;

-- Create policies for users table
CREATE POLICY "Allow authenticated users to insert their profile"
ON users
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

CREATE POLICY "Allow users to view their own profile"
ON users
FOR SELECT
TO authenticated
USING (auth.uid() = id);

CREATE POLICY "Allow users to update their own profile"
ON users
FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- ============================================
-- PART 2: FIX STORAGE POLICIES
-- ============================================

-- Drop all existing storage policies
DO $$ 
DECLARE 
    r RECORD;
BEGIN
    FOR r IN (SELECT policyname FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects') 
    LOOP
        EXECUTE 'DROP POLICY IF EXISTS "' || r.policyname || '" ON storage.objects';
    END LOOP;
END $$;

-- Create storage policies
CREATE POLICY "Allow authenticated uploads to profiles"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'profiles');

CREATE POLICY "Allow public reads from profiles"
ON storage.objects
FOR SELECT
TO public
USING (bucket_id = 'profiles');

CREATE POLICY "Allow authenticated updates to profiles"
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'profiles');

CREATE POLICY "Allow authenticated deletes from profiles"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'profiles');

-- ============================================
-- PART 3: VERIFY EVERYTHING
-- ============================================

-- Check users table policies
SELECT 
    'USERS TABLE POLICIES' as section,
    policyname,
    cmd,
    roles
FROM pg_policies
WHERE tablename = 'users'
ORDER BY policyname;

-- Check storage policies
SELECT 
    'STORAGE POLICIES' as section,
    policyname,
    cmd,
    roles
FROM pg_policies
WHERE schemaname = 'storage' 
AND tablename = 'objects'
ORDER BY policyname;

-- Check if profiles bucket exists and is public
SELECT 
    'STORAGE BUCKET' as section,
    id,
    name,
    public
FROM storage.buckets
WHERE id = 'profiles';
