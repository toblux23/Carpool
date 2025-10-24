-- ============================================
-- FIX RLS POLICIES FOR USERS TABLE
-- Run this in Supabase SQL Editor
-- ============================================

-- First, drop existing policies
DROP POLICY IF EXISTS "Users can insert own profile" ON users;
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;

-- Create new policies that work with auth.uid()
-- Policy 1: Allow authenticated users to insert their own profile
CREATE POLICY "Enable insert for authenticated users" ON users
  FOR INSERT 
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- Policy 2: Allow users to view their own profile
CREATE POLICY "Enable select for users based on user_id" ON users
  FOR SELECT 
  TO authenticated
  USING (auth.uid() = id);

-- Policy 3: Allow users to update their own profile
CREATE POLICY "Enable update for users based on user_id" ON users
  FOR UPDATE 
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Verify policies were created
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE tablename = 'users';
