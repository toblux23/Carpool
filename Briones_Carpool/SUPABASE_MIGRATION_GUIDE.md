# Supabase Migration Guide for Briones Carpool

## Overview
This guide walks you through completing the migration from Firebase + SwiftData to Supabase.

## 1. Setup Supabase Project

### Create Project
1. Go to [supabase.com](https://supabase.com)
2. Click "New Project"
3. Fill in project details
4. Wait for setup to complete (takes ~2 minutes)

### Get Credentials
1. Go to Settings → API
2. Copy your:
   - Project URL
   - Anon/Public key

### Update Configuration
In `SupabaseService.swift`, replace:
```swift
private let supabaseURL = URL(string: "YOUR_SUPABASE_URL")!
private let supabaseKey = "YOUR_SUPABASE_ANON_KEY"
```

## 2. Database Setup

### Create Tables
Run these SQL commands in Supabase SQL Editor:

```sql
-- Users table (replaces Firebase Auth + profiles)
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  phone_number TEXT,
  is_driver BOOLEAN DEFAULT false,
  is_rider BOOLEAN DEFAULT true,
  driver_license TEXT,
  profile_image_url TEXT,
  license_image_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Rides table (replaces Firestore rides collection)
CREATE TABLE rides (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id UUID REFERENCES users(id),
  from_location TEXT NOT NULL,
  to_location TEXT NOT NULL,
  departure_time TEXT NOT NULL,
  arrival_time TEXT NOT NULL,
  travel_fee INTEGER NOT NULL,
  seats_available INTEGER NOT NULL,
  time_to_travel TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Ride Requests table (replaces Firestore ride_requests)
CREATE TABLE ride_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ride_id UUID REFERENCES rides(id),
  rider_id UUID REFERENCES users(id),
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected')),
  requested_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);
```

### Enable Row Level Security (RLS)
```sql
-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE rides ENABLE ROW LEVEL SECURITY;
ALTER TABLE ride_requests ENABLE ROW LEVEL SECURITY;

-- Users can only read/update their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

-- Anyone can view rides
CREATE POLICY "Anyone can view rides" ON rides
  FOR SELECT USING (true);

-- Only authenticated users can create rides
CREATE POLICY "Authenticated users can create rides" ON rides
  FOR INSERT WITH CHECK (auth.uid() = driver_id);

-- Ride requests policies
CREATE POLICY "Users can view ride requests" ON ride_requests
  FOR SELECT USING (auth.uid() = rider_id OR auth.uid() IN (
    SELECT driver_id FROM rides WHERE id = ride_id
  ));

CREATE POLICY "Users can create ride requests" ON ride_requests
  FOR INSERT WITH CHECK (auth.uid() = rider_id);
```

## 3. Storage Setup

### Create Storage Buckets
1. Go to Storage in Supabase dashboard
2. Create bucket named `profiles`
3. Make it public
4. Set up policies:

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

## 4. iOS Project Setup

### Add Supabase Package
1. In Xcode, go to File → Add Package Dependencies
2. Add: `https://github.com/supabase/supabase-swift`
3. Select version 2.0.0 or later

### Remove Firebase Dependencies
1. Remove Firebase packages from project
2. Delete `GoogleService-Info.plist`
3. Clean build folder

## 5. Remaining Updates Needed

The following files still need manual updates to work with Supabase:

### Update ContentView.swift
Remove Firebase AuthViewModel reference:
```swift
NavigationLink(destination: AuthContainerView().environmentObject(SupabaseService.shared))
```

### Update Views with Data Loading
Files that need Supabase integration for data loading:
- `find_ride.swift` - Update ride fetching logic
- `add_rides.swift` - Update ride creation logic  
- `Dashboard.swift` - Update ride requests logic
- `Homepage.swift` - Update profile loading logic

### Example: Update FindRideView
```swift
func loadRides() {
    Task {
        do {
            rides = try await supabaseService.fetchRides()
            isLoading = false
        } catch {
            alertMessage = error.localizedDescription
            showingAlert = true
            isLoading = false
        }
    }
}
```

## 6. Testing

1. Build and run the app
2. Test sign up/sign in flow
3. Test profile setup with image uploads
4. Test ride creation and finding
5. Verify data appears in Supabase dashboard

## 7. Benefits After Migration

✅ **Unified Backend**: Single service for auth, database, and storage  
✅ **Cost Effective**: Better free tier (1GB storage vs Firebase's paid storage)  
✅ **SQL Power**: PostgreSQL > Firestore for complex queries  
✅ **Real-time**: Built-in subscriptions for live updates  
✅ **Self-hosted Option**: Can migrate to self-hosted later  

## Troubleshooting

### Common Issues
1. **Build Errors**: Clean build folder and rebuild
2. **Auth Issues**: Check Supabase project URL/key
3. **Upload Errors**: Verify storage bucket policies
4. **Data Not Loading**: Check RLS policies

### Getting Help
- Supabase Documentation: https://supabase.com/docs
- Discord Community: https://discord.supabase.com
- GitHub Issues: https://github.com/supabase/supabase-swift
