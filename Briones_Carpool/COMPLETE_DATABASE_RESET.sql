-- ============================================
-- COMPLETE DATABASE RESET AND FIX
-- Run this ENTIRE script in Supabase SQL Editor
-- ============================================

-- ============================================
-- STEP 1: DISABLE EMAIL CONFIRMATION (CRITICAL!)
-- ============================================
-- This is why your users are "Waiting for verification"
-- You need to disable this in the Supabase Dashboard:
-- Go to: Authentication → Settings → Email Auth
-- UNCHECK "Enable email confirmations"
-- Then save settings

-- ============================================
-- STEP 2: DROP AND RECREATE USERS TABLE
-- ============================================

-- Drop the existing users table completely
DROP TABLE IF EXISTS users CASCADE;

-- Create fresh users table
CREATE TABLE users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT,
  phone_number TEXT,
  is_driver BOOLEAN DEFAULT false,
  is_rider BOOLEAN DEFAULT true,
  driver_license TEXT,
  profile_image_url TEXT,
  license_image_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- ============================================
-- STEP 3: CREATE SIMPLE, WORKING POLICIES
-- ============================================

-- Policy 1: Allow authenticated users to insert their own profile
CREATE POLICY "users_insert_policy"
ON users
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

-- Policy 2: Allow users to view their own profile
CREATE POLICY "users_select_policy"
ON users
FOR SELECT
TO authenticated
USING (auth.uid() = id);

-- Policy 3: Allow users to update their own profile
CREATE POLICY "users_update_policy"
ON users
FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- ============================================
-- STEP 4: FIX STORAGE POLICIES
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

-- Create simple storage policies
CREATE POLICY "storage_insert_policy"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'profiles');

CREATE POLICY "storage_select_policy"
ON storage.objects
FOR SELECT
TO public
USING (bucket_id = 'profiles');

CREATE POLICY "storage_update_policy"
ON storage.objects
FOR UPDATE
TO authenticated
USING (bucket_id = 'profiles');

CREATE POLICY "storage_delete_policy"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'profiles');

-- ============================================
-- STEP 5: VERIFY EVERYTHING
-- ============================================

-- Check users table exists
SELECT 'USERS TABLE' as check_type, 
       EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'users') as exists;

-- Check users table policies
SELECT 'USERS POLICIES' as check_type, 
       policyname, cmd, roles
FROM pg_policies
WHERE tablename = 'users'
ORDER BY policyname;

-- Check storage policies
SELECT 'STORAGE POLICIES' as check_type,
       policyname, cmd, roles
FROM pg_policies
WHERE schemaname = 'storage' 
AND tablename = 'objects'
ORDER BY policyname;

-- Check profiles bucket
SELECT 'PROFILES BUCKET' as check_type,
       id, name, public
FROM storage.buckets
WHERE id = 'profiles';
