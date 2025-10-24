-- ============================================
-- FIX STORAGE POLICIES FOR PROFILES BUCKET
-- Run this in Supabase SQL Editor
-- ============================================

-- First, check if policies exist and drop them
DROP POLICY IF EXISTS "Users can upload own images" ON storage.objects;
DROP POLICY IF EXISTS "Public can view images" ON storage.objects;
DROP POLICY IF EXISTS "Users can upload to own folder" ON storage.objects;
DROP POLICY IF EXISTS "Anyone can view profiles" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload" ON storage.objects;

-- Create policy for uploading images (INSERT)
CREATE POLICY "Authenticated users can upload to profiles" 
ON storage.objects
FOR INSERT 
TO authenticated
WITH CHECK (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- Create policy for viewing images (SELECT)
CREATE POLICY "Anyone can view profile images" 
ON storage.objects
FOR SELECT 
TO public
USING (bucket_id = 'profiles');

-- Create policy for updating images (UPDATE)
CREATE POLICY "Users can update own images" 
ON storage.objects
FOR UPDATE 
TO authenticated
USING (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
)
WITH CHECK (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- Create policy for deleting images (DELETE)
CREATE POLICY "Users can delete own images" 
ON storage.objects
FOR DELETE 
TO authenticated
USING (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- Verify policies were created
SELECT 
    policyname,
    cmd,
    roles,
    qual
FROM pg_policies
WHERE schemaname = 'storage' 
AND tablename = 'objects';
