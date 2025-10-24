-- ============================================
-- DATABASE ENHANCEMENTS FOR CARPOOL APP
-- Run this in Supabase SQL Editor
-- ============================================

-- ============================================
-- STEP 1: DROP AND RECREATE USERS TABLE WITH ENHANCEMENTS
-- ============================================

DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT NOT NULL,
  phone_number TEXT NOT NULL,
  is_driver BOOLEAN DEFAULT false,
  is_rider BOOLEAN DEFAULT true,
  driver_license TEXT,
  profile_image_url TEXT,
  license_image_url TEXT,
  
  -- Driver verification status
  driver_status TEXT CHECK (driver_status IN ('pending', 'verified', 'rejected', 'none')) DEFAULT 'none',
  driver_verified_at TIMESTAMP WITH TIME ZONE,
  driver_rejection_reason TEXT,
  
  -- Additional profile fields
  bio TEXT,
  rating DECIMAL(3,2) DEFAULT 0.00,
  total_rides_as_driver INTEGER DEFAULT 0,
  total_rides_as_rider INTEGER DEFAULT 0,
  
  -- Preferences
  smoking_allowed BOOLEAN DEFAULT false,
  pets_allowed BOOLEAN DEFAULT false,
  music_preference TEXT,
  
  -- Account status
  is_active BOOLEAN DEFAULT true,
  is_banned BOOLEAN DEFAULT false,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "users_insert_policy"
ON users FOR INSERT TO authenticated
WITH CHECK (auth.uid() = id);

CREATE POLICY "users_select_policy"
ON users FOR SELECT TO authenticated
USING (auth.uid() = id OR is_active = true);

CREATE POLICY "users_update_policy"
ON users FOR UPDATE TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- ============================================
-- STEP 2: CREATE RIDES TABLE
-- ============================================

DROP TABLE IF EXISTS rides CASCADE;

CREATE TABLE rides (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  driver_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Route information
  from_location TEXT NOT NULL,
  to_location TEXT NOT NULL,
  from_latitude DECIMAL(10, 8),
  from_longitude DECIMAL(11, 8),
  to_latitude DECIMAL(10, 8),
  to_longitude DECIMAL(11, 8),
  
  -- Timing
  departure_time TIMESTAMP WITH TIME ZONE NOT NULL,
  estimated_arrival_time TIMESTAMP WITH TIME ZONE,
  actual_departure_time TIMESTAMP WITH TIME ZONE,
  actual_arrival_time TIMESTAMP WITH TIME ZONE,
  
  -- Capacity and pricing
  available_seats INTEGER NOT NULL CHECK (available_seats > 0),
  total_seats INTEGER NOT NULL CHECK (total_seats > 0),
  price_per_seat DECIMAL(10, 2) NOT NULL CHECK (price_per_seat >= 0),
  
  -- Ride details
  vehicle_model TEXT,
  vehicle_color TEXT,
  vehicle_plate TEXT,
  
  -- Preferences
  smoking_allowed BOOLEAN DEFAULT false,
  pets_allowed BOOLEAN DEFAULT false,
  luggage_space TEXT,
  
  -- Status
  status TEXT CHECK (status IN ('scheduled', 'in_progress', 'completed', 'cancelled')) DEFAULT 'scheduled',
  cancellation_reason TEXT,
  
  -- Additional info
  notes TEXT,
  recurring BOOLEAN DEFAULT false,
  recurring_days TEXT[], -- ['monday', 'wednesday', 'friday']
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE rides ENABLE ROW LEVEL SECURITY;

-- Policies for rides
CREATE POLICY "rides_insert_policy"
ON rides FOR INSERT TO authenticated
WITH CHECK (auth.uid() = driver_id);

CREATE POLICY "rides_select_policy"
ON rides FOR SELECT TO authenticated
USING (true); -- Anyone can view rides

CREATE POLICY "rides_update_policy"
ON rides FOR UPDATE TO authenticated
USING (auth.uid() = driver_id)
WITH CHECK (auth.uid() = driver_id);

CREATE POLICY "rides_delete_policy"
ON rides FOR DELETE TO authenticated
USING (auth.uid() = driver_id);

-- ============================================
-- STEP 3: CREATE RIDE REQUESTS TABLE
-- ============================================

DROP TABLE IF EXISTS ride_requests CASCADE;

CREATE TABLE ride_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ride_id UUID NOT NULL REFERENCES rides(id) ON DELETE CASCADE,
  rider_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Request details
  seats_requested INTEGER NOT NULL DEFAULT 1 CHECK (seats_requested > 0),
  pickup_location TEXT,
  pickup_latitude DECIMAL(10, 8),
  pickup_longitude DECIMAL(11, 8),
  
  -- Status
  status TEXT CHECK (status IN ('pending', 'accepted', 'rejected', 'cancelled')) DEFAULT 'pending',
  rejection_reason TEXT,
  
  -- Payment
  total_price DECIMAL(10, 2),
  payment_status TEXT CHECK (payment_status IN ('pending', 'paid', 'refunded')) DEFAULT 'pending',
  
  -- Communication
  message TEXT,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  
  UNIQUE(ride_id, rider_id) -- Prevent duplicate requests
);

-- Enable RLS
ALTER TABLE ride_requests ENABLE ROW LEVEL SECURITY;

-- Policies for ride requests
CREATE POLICY "ride_requests_insert_policy"
ON ride_requests FOR INSERT TO authenticated
WITH CHECK (auth.uid() = rider_id);

CREATE POLICY "ride_requests_select_policy"
ON ride_requests FOR SELECT TO authenticated
USING (
  auth.uid() = rider_id OR 
  auth.uid() IN (SELECT driver_id FROM rides WHERE id = ride_id)
);

CREATE POLICY "ride_requests_update_policy"
ON ride_requests FOR UPDATE TO authenticated
USING (
  auth.uid() = rider_id OR 
  auth.uid() IN (SELECT driver_id FROM rides WHERE id = ride_id)
);

CREATE POLICY "ride_requests_delete_policy"
ON ride_requests FOR DELETE TO authenticated
USING (auth.uid() = rider_id);

-- ============================================
-- STEP 4: CREATE REVIEWS TABLE
-- ============================================

DROP TABLE IF EXISTS reviews CASCADE;

CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ride_id UUID NOT NULL REFERENCES rides(id) ON DELETE CASCADE,
  reviewer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reviewee_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Review content
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  
  -- Review categories
  punctuality_rating INTEGER CHECK (punctuality_rating >= 1 AND punctuality_rating <= 5),
  communication_rating INTEGER CHECK (communication_rating >= 1 AND communication_rating <= 5),
  cleanliness_rating INTEGER CHECK (cleanliness_rating >= 1 AND cleanliness_rating <= 5),
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  
  UNIQUE(ride_id, reviewer_id, reviewee_id) -- One review per ride per person
);

-- Enable RLS
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;

-- Policies for reviews
CREATE POLICY "reviews_insert_policy"
ON reviews FOR INSERT TO authenticated
WITH CHECK (auth.uid() = reviewer_id);

CREATE POLICY "reviews_select_policy"
ON reviews FOR SELECT TO authenticated
USING (true); -- Anyone can view reviews

-- ============================================
-- STEP 5: CREATE NOTIFICATIONS TABLE
-- ============================================

DROP TABLE IF EXISTS notifications CASCADE;

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  
  -- Notification content
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT CHECK (type IN ('ride_request', 'request_accepted', 'request_rejected', 'ride_cancelled', 'ride_reminder', 'review', 'system')) NOT NULL,
  
  -- Related entities
  ride_id UUID REFERENCES rides(id) ON DELETE CASCADE,
  request_id UUID REFERENCES ride_requests(id) ON DELETE CASCADE,
  
  -- Status
  is_read BOOLEAN DEFAULT false,
  read_at TIMESTAMP WITH TIME ZONE,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Policies for notifications
CREATE POLICY "notifications_insert_policy"
ON notifications FOR INSERT TO authenticated
WITH CHECK (true); -- System can create notifications

CREATE POLICY "notifications_select_policy"
ON notifications FOR SELECT TO authenticated
USING (auth.uid() = user_id);

CREATE POLICY "notifications_update_policy"
ON notifications FOR UPDATE TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- ============================================
-- STEP 6: CREATE INDEXES FOR PERFORMANCE
-- ============================================

-- Users indexes
CREATE INDEX idx_users_driver_status ON users(driver_status);
CREATE INDEX idx_users_is_active ON users(is_active);

-- Rides indexes
CREATE INDEX idx_rides_driver_id ON rides(driver_id);
CREATE INDEX idx_rides_status ON rides(status);
CREATE INDEX idx_rides_departure_time ON rides(departure_time);
CREATE INDEX idx_rides_from_location ON rides(from_location);
CREATE INDEX idx_rides_to_location ON rides(to_location);

-- Ride requests indexes
CREATE INDEX idx_ride_requests_ride_id ON ride_requests(ride_id);
CREATE INDEX idx_ride_requests_rider_id ON ride_requests(rider_id);
CREATE INDEX idx_ride_requests_status ON ride_requests(status);

-- Reviews indexes
CREATE INDEX idx_reviews_reviewee_id ON reviews(reviewee_id);
CREATE INDEX idx_reviews_ride_id ON reviews(ride_id);

-- Notifications indexes
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_is_read ON notifications(is_read);
CREATE INDEX idx_notifications_created_at ON notifications(created_at DESC);

-- ============================================
-- STEP 7: CREATE FUNCTIONS FOR AUTOMATIC UPDATES
-- ============================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_rides_updated_at BEFORE UPDATE ON rides
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_ride_requests_updated_at BEFORE UPDATE ON ride_requests
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to update user ratings
CREATE OR REPLACE FUNCTION update_user_rating()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE users
    SET rating = (
        SELECT COALESCE(AVG(rating), 0)
        FROM reviews
        WHERE reviewee_id = NEW.reviewee_id
    )
    WHERE id = NEW.reviewee_id;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger to update rating when review is added
CREATE TRIGGER update_rating_on_review AFTER INSERT ON reviews
    FOR EACH ROW EXECUTE FUNCTION update_user_rating();

-- ============================================
-- STEP 8: VERIFY EVERYTHING
-- ============================================

SELECT 'TABLES CREATED' as status;

SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('users', 'rides', 'ride_requests', 'reviews', 'notifications')
ORDER BY table_name;
