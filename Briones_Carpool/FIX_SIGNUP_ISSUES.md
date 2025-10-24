# 🔧 Fix Sign Up Issues - Complete Guide

## 🐛 Issues You're Experiencing

1. **Invalid Email Error**: `"Email address \"rider@email.com\" is invalid"`
2. **RLS Policy Error**: `"new row violates row-level security policy for table \"users\""`

---

## ✅ Solution 1: Fix RLS Policies (CRITICAL)

The main issue is with Row-Level Security policies. Run this SQL in **Supabase SQL Editor**:

### Step 1: Open Supabase SQL Editor
1. Go to your Supabase Dashboard
2. Click **SQL Editor** in the left sidebar
3. Click **New query**

### Step 2: Run This SQL

```sql
-- ============================================
-- FIX RLS POLICIES FOR USERS TABLE
-- ============================================

-- Drop existing policies that might be causing issues
DROP POLICY IF EXISTS "Users can insert own profile" ON users;
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Enable insert for authenticated users" ON users;
DROP POLICY IF EXISTS "Enable select for users based on user_id" ON users;
DROP POLICY IF EXISTS "Enable update for users based on user_id" ON users;

-- Create new policies that work correctly
CREATE POLICY "Users can insert own profile" ON users
  FOR INSERT 
  TO authenticated
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can view own profile" ON users
  FOR SELECT 
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE 
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Verify policies were created successfully
SELECT 
  schemaname, 
  tablename, 
  policyname, 
  permissive, 
  roles, 
  cmd 
FROM pg_policies
WHERE tablename = 'users';
```

### Step 3: Click "Run" or press Cmd+Enter

You should see output showing the 3 policies were created.

---

## ✅ Solution 2: Fix Email Validation

### Option A: Use Valid Email Format (Recommended)
Instead of `rider@email.com`, use a real email format like:
- `rider@gmail.com`
- `test@example.com`
- `user123@test.com`

### Option B: Disable Email Validation in Supabase (Not Recommended)
1. Go to **Authentication → Settings** in Supabase
2. Look for email validation settings
3. Adjust as needed (but keeping validation is safer)

---

## ✅ Solution 3: Verify Table Structure

Make sure your `users` table has the correct structure:

```sql
-- Check table structure
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'users'
ORDER BY ordinal_position;

-- If table doesn't exist or is wrong, recreate it:
DROP TABLE IF EXISTS users CASCADE;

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
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
```

---

## 🧪 Testing Steps

### After fixing RLS policies:

1. **Clean Build** in Xcode (Shift + Cmd + K)
2. **Build** the project (Cmd + B)
3. **Run** the app (Cmd + R)
4. **Try signing up** with a valid email like `test@gmail.com`

### What You Should See in Console:

```
✅ Sign up successful for: test@gmail.com
✅ Initial profile created for user: test@gmail.com
```

OR if initial profile fails (which is OK):

```
✅ Sign up successful for: test@gmail.com
❌ Error creating initial profile: ...
⚠️ Continuing without initial profile - will be created during profile setup
```

Then when you complete profile setup:

```
✅ Profile saved for user: John Doe - test@gmail.com
```

---

## 📁 Storage Bucket Structure

Yes, your understanding is correct! The structure should be:

```
profiles (bucket)
├── userId1 (folder)
│   ├── profile.jpg
│   └── license.jpg
├── userId2 (folder)
│   ├── profile.jpg
│   └── license.jpg
└── userId3 (folder)
    ├── profile.jpg
    └── license.jpg
```

### Storage Policies

Make sure you have these storage policies:

```sql
-- Allow authenticated users to upload to their own folder
CREATE POLICY "Users can upload own images" ON storage.objects
  FOR INSERT 
  TO authenticated
  WITH CHECK (
    bucket_id = 'profiles' AND 
    (storage.foldername(name))[1] = auth.uid()::text
  );

-- Allow public to view images
CREATE POLICY "Public can view images" ON storage.objects
  FOR SELECT 
  TO public
  USING (bucket_id = 'profiles');
```

---

## 🔍 Debugging Checklist

After running the fixes, verify:

### In Supabase Dashboard:

- [ ] **Table Editor → users**: Table exists with correct columns
- [ ] **Table Editor → users**: RLS is enabled (shield icon)
- [ ] **SQL Editor**: Run the verify query to see 3 policies
- [ ] **Storage**: `profiles` bucket exists and is public

### In Xcode:

- [ ] Build succeeds without errors
- [ ] Console shows ✅ for sign up
- [ ] Console shows ✅ or ⚠️ for profile creation (both are OK)

### Test Sign Up:

- [ ] Use valid email format (e.g., `test@gmail.com`)
- [ ] Password is at least 6 characters
- [ ] Passwords match
- [ ] Profile setup completes
- [ ] Check Supabase Auth → Users (user should appear)
- [ ] Check Table Editor → users (row should appear)

---

## 🆘 Still Having Issues?

### If RLS error persists:

1. Check that you ran the SQL to drop and recreate policies
2. Verify RLS is enabled: `ALTER TABLE users ENABLE ROW LEVEL SECURITY;`
3. Check the user ID matches: The `id` in users table must match `auth.uid()`

### If email validation fails:

1. Use a real email format (e.g., `user@gmail.com`)
2. Check Supabase Auth settings for email validation rules
3. Try a different email domain

### If nothing works:

1. Delete the `users` table completely
2. Recreate it using the SQL above
3. Recreate the policies
4. Try again with a fresh email

---

## 📊 Expected Flow After Fixes

1. User enters valid email (e.g., `test@gmail.com`) and password
2. ✅ User created in Supabase Authentication
3. ✅ or ⚠️ Initial profile row attempted (may fail, that's OK)
4. User completes profile setup (name, phone, role, images)
5. ✅ Profile row created/updated in users table
6. ✅ Images uploaded to storage/profiles/userId/
7. User navigates to main app

The key fix is the RLS policies - run that SQL first!
