# 🚀 Quick Start Checklist - Fix Sign Up & Profile Creation

## ✅ Code is Already Updated!
I've modified `SupabaseService.swift` to use the real Supabase SDK. Now follow these steps:

---

## 📦 Step 1: Add Supabase Package (5 minutes)

### In Xcode (which should now be open):

1. **Click on the project file** (blue icon at the top of the file navigator)
2. **Go to: File → Add Package Dependencies...**
3. **Paste this URL** in the search box:
   ```
   https://github.com/supabase/supabase-swift
   ```
4. **Click "Add Package"**
5. **Select version**: Choose "Up to Next Major Version" with `2.0.0`
6. **Click "Add Package"** again
7. **Wait** for Xcode to download and integrate the package

---

## 🗄️ Step 2: Setup Database Table (2 minutes)

### In Supabase Dashboard:

1. Go to **SQL Editor** in your Supabase dashboard
2. **Copy and paste** this SQL:

```sql
-- Create users table (if not exists)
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

-- Allow users to insert their own profile
CREATE POLICY "Users can insert own profile" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);

-- Allow users to view their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

-- Allow users to update their own profile
CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);
```

3. **Click "Run"** or press **Cmd+Enter**

---

## 📁 Step 3: Setup Storage Bucket (2 minutes)

### In Supabase Dashboard:

1. Go to **Storage** in the left sidebar
2. Click **"New bucket"**
3. Name it: `profiles`
4. Make it **Public** (toggle the switch)
5. Click **"Create bucket"**

### Add Storage Policies:

1. Click on the `profiles` bucket
2. Go to **Policies** tab
3. Click **"New policy"**
4. Use this SQL:

```sql
-- Allow authenticated users to upload
CREATE POLICY "Users can upload own images" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'profiles' AND 
    auth.uid()::text = (storage.foldername(name))[1]
  );

-- Allow public to view images
CREATE POLICY "Public can view images" ON storage.objects
  FOR SELECT USING (bucket_id = 'profiles');
```

---

## 🔨 Step 4: Build & Test (3 minutes)

### In Xcode:

1. **Clean Build Folder**
   - Press: **Shift + Cmd + K**
   - Or: **Product → Clean Build Folder**

2. **Build the Project**
   - Press: **Cmd + B**
   - Wait for build to complete
   - Fix any errors if they appear (there shouldn't be any)

3. **Run the App**
   - Press: **Cmd + R**
   - Or click the Play button

4. **Test Sign Up**
   - Click "Sign up"
   - Enter a test email and password
   - Complete the profile setup
   - Watch the Xcode console for ✅ success messages

---

## ✅ Verification Checklist

After signing up, verify these in **Supabase Dashboard**:

- [ ] **Authentication → Users**: New user appears
- [ ] **Table Editor → users**: New row with user data
- [ ] **Storage → profiles**: Images uploaded (after profile setup)

### In Xcode Console, you should see:
```
✅ Sign up successful for: test@example.com
✅ Initial profile created for user: test@example.com
✅ Profile saved for user: John Doe - test@example.com
✅ Image uploaded successfully: https://...
```

---

## 🐛 If Something Goes Wrong

### Build Errors?
- Make sure the Supabase package was added correctly
- Clean build folder (Shift + Cmd + K) and rebuild
- Restart Xcode

### Sign Up Fails?
- Check Xcode console for ❌ error messages
- Verify Supabase URL and key in `SupabaseService.swift` (line 57-58)
- Check your internet connection

### Profile Not Created?
- Verify the `users` table exists in Supabase
- Check RLS policies are set up correctly
- Look for error messages in Xcode console

### Images Don't Upload?
- Verify the `profiles` bucket exists
- Make sure it's set to **Public**
- Check storage policies are configured

---

## 📞 Need Help?

Check these files for more details:
- `SUPABASE_SETUP_INSTRUCTIONS.md` - Detailed setup guide
- `SUPABASE_INTEGRATION_SUMMARY.md` - Technical details of changes
- `SUPABASE_MIGRATION_GUIDE.md` - Original migration guide

Look for emoji indicators in console:
- ✅ = Success
- ❌ = Error  
- 📸 = Image operation

---

## 🎉 Success!

Once you see users in your Supabase Authentication and rows in the users table, you're all set! The app is now fully integrated with Supabase for authentication and profile management.
