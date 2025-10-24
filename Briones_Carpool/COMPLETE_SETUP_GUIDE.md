# Complete Setup Guide - Final Steps

## Great Progress!
You successfully signed up and reached profile setup! Now fix the image upload.

## Fix Storage Policies

### In Supabase SQL Editor, run this:

```sql
DROP POLICY IF EXISTS "Users can upload own images" ON storage.objects;
DROP POLICY IF EXISTS "Public can view images" ON storage.objects;
DROP POLICY IF EXISTS "Users can upload to own folder" ON storage.objects;
DROP POLICY IF EXISTS "Anyone can view profiles" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload" ON storage.objects;

CREATE POLICY "Authenticated users can upload to profiles" 
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Anyone can view profile images" 
ON storage.objects FOR SELECT TO public
USING (bucket_id = 'profiles');

CREATE POLICY "Users can update own images" 
ON storage.objects FOR UPDATE TO authenticated
USING (
    bucket_id = 'profiles' AND
    (storage.foldername(name))[1] = auth.uid()::text
);
```

## Code Fixed
I fixed the image path - removed duplicate "profiles/" prefix.

## Test Again
1. Clean build (Shift + Cmd + K)
2. Run app (Cmd + R)
3. Complete profile setup with images
4. Should work now!
