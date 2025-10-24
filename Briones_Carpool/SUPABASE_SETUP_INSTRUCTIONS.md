# Supabase Swift SDK Setup Instructions

## ✅ Code Changes Complete

I've updated your `SupabaseService.swift` to use the **real Supabase Swift SDK** instead of placeholder code. Now you need to add the Supabase package to your Xcode project.

## 📦 Step 1: Add Supabase Swift Package

1. **Open your project in Xcode**
   - Open `Briones_Carpool.xcodeproj`

2. **Add Package Dependency**
   - Go to **File → Add Package Dependencies...**
   - In the search bar, paste: `https://github.com/supabase/supabase-swift`
   - Click **Add Package**
   - Select version: **2.0.0 or later** (use the latest stable version)
   - Click **Add Package** again to confirm

3. **Select Target**
   - Make sure `Briones_Carpool` target is selected
   - Click **Add Package**

## 🗄️ Step 2: Verify Database Tables

Make sure your Supabase database has the `users` table with the correct schema. Run this SQL in your Supabase SQL Editor:

```sql
-- Check if users table exists
SELECT * FROM information_schema.tables WHERE table_name = 'users';

-- If it doesn't exist, create it:
CREATE TABLE IF NOT EXISTS users (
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

-- Enable Row Level Security
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);
```

## 📁 Step 3: Setup Storage Bucket

1. Go to **Storage** in your Supabase dashboard
2. Create a bucket named `profiles`
3. Make it **public**
4. Set up storage policies:

```sql
-- Allow authenticated users to upload to their own folder
CREATE POLICY "Users can upload own images" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'profiles' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Allow public read access
CREATE POLICY "Public can view images" ON storage.objects
  FOR SELECT USING (bucket_id = 'profiles');
```

## 🔧 Step 4: Build and Test

1. **Clean Build Folder**
   - In Xcode: **Product → Clean Build Folder** (Shift + Cmd + K)

2. **Build Project**
   - Press **Cmd + B** to build
   - Fix any compilation errors if they appear

3. **Run the App**
   - Press **Cmd + R** to run
   - Try signing up with a new account

## ✅ What Should Happen Now

When you sign up:
1. ✅ User will be created in **Supabase Authentication**
2. ✅ A row will be created in the **users table** (profiles)
3. ✅ Profile setup will update the user row with full details
4. ✅ Images will be uploaded to **Supabase Storage**

## 🐛 Troubleshooting

### If you get "No such module 'Supabase'" error:
- Make sure you added the package correctly
- Clean build folder and rebuild
- Restart Xcode

### If sign up doesn't create a user:
- Check the Xcode console for error messages (look for ❌ emoji)
- Verify your Supabase URL and anon key in `SupabaseService.swift`
- Check RLS policies in Supabase dashboard

### If profile creation fails:
- Check that the `users` table exists
- Verify the table schema matches the `UserProfileData` model
- Check RLS policies allow INSERT for authenticated users

## 📊 Monitoring

After signing up, check:
1. **Supabase Dashboard → Authentication → Users** - Should see new user
2. **Supabase Dashboard → Table Editor → users** - Should see profile row
3. **Xcode Console** - Should see ✅ success messages

## 🔍 Debug Logs

The updated code includes helpful emoji-based logging:
- ✅ = Success
- ❌ = Error
- 📸 = Image upload

Watch the Xcode console for these messages to track what's happening.
