# 🎯 Ride Request Feature - Implementation Plan

## 📋 Current Status

### **What Exists:**
- ✅ Database table `ride_requests` with full schema
- ✅ RideRequest model in `Ride_Request.swift`
- ✅ UI buttons in `find_ride.swift` (Request/Cancel)
- ❌ `requestRide()` function is just a TODO placeholder
- ❌ No actual database operations
- ❌ No request tracking/management

### **What's Missing:**
1. **Create ride request** - Insert into database
2. **Cancel ride request** - Delete from database
3. **Fetch user's requests** - Load pending requests
4. **Accept/Reject requests** - Driver actions (Dashboard)
5. **Update ride available seats** - When request accepted

---

## 🎯 Implementation Goals

### **Phase 1: Basic Request/Cancel** (Priority: HIGH)
- ✅ Rider can request a ride
- ✅ Rider can cancel their request
- ✅ Track request status (pending/accepted/rejected)
- ✅ Update UI based on request status

### **Phase 2: Driver Management** (Priority: MEDIUM)
- ✅ Driver sees incoming requests in Dashboard
- ✅ Driver can accept/reject requests
- ✅ Update available seats when accepted
- ✅ Notify rider of status change

### **Phase 3: Enhanced Features** (Priority: LOW)
- Payment integration
- Pickup location specification
- Real-time notifications
- Chat between rider/driver

---

## 📊 Database Schema

### **ride_requests Table:**
```sql
CREATE TABLE ride_requests (
  id UUID PRIMARY KEY,
  ride_id UUID REFERENCES rides(id),
  rider_id UUID REFERENCES users(id),
  seats_requested INTEGER DEFAULT 1,
  status TEXT ('pending', 'accepted', 'rejected', 'cancelled'),
  message TEXT,
  total_price DECIMAL(10, 2),
  payment_status TEXT,
  created_at TIMESTAMP,
  updated_at TIMESTAMP,
  UNIQUE(ride_id, rider_id)  -- One request per rider per ride
)
```

---

## 🔧 Implementation Steps

### **Step 1: Update RideRequest Model**

**Current:**
```swift
struct RideRequest: Identifiable, Codable {
    let id: String
    let riderId: String
    let requesterName: String
    var requesterImageData: Data?
    let requestedAt: Date
    let rideId: String
    let status: String
}
```

**Needs:**
- Change `id`, `riderId`, `rideId` to UUID
- Add `seatsRequested`, `message`, `totalPrice`
- Add optional fields for requester info (populated from join)

---

### **Step 2: Implement SupabaseService Methods**

#### **A. requestRide()**
```swift
func requestRide(rideId: UUID, seatsRequested: Int, message: String?) async throws -> RideRequest {
    guard let user = currentUser else { throw error }
    
    // 1. Check if request already exists
    // 2. Check if ride has enough seats
    // 3. Calculate total price
    // 4. Insert into ride_requests table
    // 5. Return created request
}
```

#### **B. cancelRideRequest()**
```swift
func cancelRideRequest(requestId: UUID) async throws {
    // 1. Verify user owns the request
    // 2. Update status to 'cancelled' OR delete
    // 3. Return success
}
```

#### **C. fetchMyRideRequests()**
```swift
func fetchMyRideRequests() async throws -> [RideRequest] {
    // 1. Fetch all requests where rider_id = current user
    // 2. Join with rides table for ride details
    // 3. Join with users table for driver info
    // 4. Return list
}
```

#### **D. fetchRideRequests(for rideId:)**
```swift
func fetchRideRequests(for rideId: UUID) async throws -> [RideRequest] {
    // 1. Fetch all requests for specific ride
    // 2. Join with users table for rider info
    // 3. Return list (for driver to see)
}
```

#### **E. acceptRideRequest()**
```swift
func acceptRideRequest(requestId: UUID) async throws {
    // 1. Verify user is the driver
    // 2. Update request status to 'accepted'
    // 3. Decrease available_seats in rides table
    // 4. Update payment_status
}
```

#### **F. rejectRideRequest()**
```swift
func rejectRideRequest(requestId: UUID, reason: String?) async throws {
    // 1. Verify user is the driver
    // 2. Update request status to 'rejected'
    // 3. Store rejection reason
}
```

---

### **Step 3: Update find_ride.swift**

#### **Current Flow:**
```
User taps "Request" 
→ Calls requestRide() 
→ Shows alert "Successfully requested"
→ Button changes to "Cancel"
```

#### **Enhanced Flow:**
```
User taps "Request"
→ Check if already requested
→ Show confirmation dialog (seats, price)
→ Call requestRide()
→ Store request ID locally
→ Update UI to show "Cancel" button
→ Show success message

User taps "Cancel"
→ Show confirmation dialog
→ Call cancelRideRequest()
→ Remove from local tracking
→ Update UI to show "Request" button
```

---

### **Step 4: Update Dashboard.swift**

#### **Add Requests Tab:**
```swift
RequestsView() {
    // Show incoming ride requests
    ForEach(rideRequests) { request in
        RequestCard(
            requesterName: request.requesterName,
            seatsRequested: request.seatsRequested,
            message: request.message,
            onAccept: { acceptRequest(request.id) },
            onReject: { rejectRequest(request.id) }
        )
    }
}
```

---

## 🎨 UI/UX Enhancements

### **Find Ride Page:**
- ✅ Show "Requested" badge on requested rides
- ✅ Disable request button if no seats available
- ✅ Show seats requested count
- ✅ Confirmation dialog before requesting

### **Dashboard - Requests Tab:**
- ✅ Show pending requests count badge
- ✅ Display requester profile picture
- ✅ Show message from requester
- ✅ Accept/Reject buttons
- ✅ Show total price

---

## 🔐 Security Considerations

### **Database Policies (Already in SQL):**
- ✅ Users can only insert requests as themselves
- ✅ Users can only see their own requests OR requests for their rides
- ✅ Only drivers can accept/reject requests
- ✅ Only riders can cancel their own requests
- ✅ UNIQUE constraint prevents duplicate requests

### **App-Level Checks:**
- Check available seats before requesting
- Verify user isn't requesting their own ride
- Validate seats_requested > 0
- Check ride status is 'scheduled'

---

## 📱 User Stories

### **As a Rider:**
1. I can request a ride by tapping "Request"
2. I can see which rides I've requested
3. I can cancel my request before it's accepted
4. I can see if my request was accepted/rejected
5. I can't request the same ride twice

### **As a Driver:**
1. I can see all incoming requests for my rides
2. I can accept requests (up to available seats)
3. I can reject requests with a reason
4. I see available seats decrease when I accept
5. I can't accept more requests than seats available

---

## 🧪 Testing Checklist

### **Request Flow:**
- [ ] Create ride with Account A
- [ ] Sign in with Account B
- [ ] Request ride from Account B
- [ ] Verify request appears in database
- [ ] Verify "Request" button changes to "Cancel"
- [ ] Cancel request
- [ ] Verify request removed/cancelled in database

### **Driver Flow:**
- [ ] Sign in with Account A (driver)
- [ ] Go to Dashboard → Requests tab
- [ ] See request from Account B
- [ ] Accept request
- [ ] Verify available_seats decreased
- [ ] Verify request status = 'accepted'

### **Edge Cases:**
- [ ] Can't request with 0 available seats
- [ ] Can't request own ride
- [ ] Can't request same ride twice
- [ ] Can't accept more requests than seats
- [ ] Cancelled requests don't show up

---

## 🚀 Implementation Priority

### **Phase 1 (Now):**
1. ✅ Update RideRequest model
2. ✅ Implement requestRide()
3. ✅ Implement cancelRideRequest()
4. ✅ Update find_ride.swift UI
5. ✅ Test request/cancel flow

### **Phase 2 (Next):**
1. Implement fetchRideRequests()
2. Update Dashboard to show requests
3. Implement acceptRideRequest()
4. Implement rejectRideRequest()
5. Test driver flow

### **Phase 3 (Later):**
1. Add notifications
2. Add payment integration
3. Add chat feature
4. Add pickup location

---

## 📝 Code Structure

```
Models/
  ├── Ride_Request.swift (update model)

Services/
  ├── SupabaseService.swift
      ├── requestRide()
      ├── cancelRideRequest()
      ├── fetchMyRideRequests()
      ├── fetchRideRequests(for:)
      ├── acceptRideRequest()
      └── rejectRideRequest()

Views/
  ├── find_ride.swift (update UI)
  ├── Dashboard.swift (add requests management)
  └── RequestsView.swift (new view for driver)
```

---

## 🎯 Success Criteria

- ✅ Rider can request rides
- ✅ Rider can cancel requests
- ✅ Driver can see requests
- ✅ Driver can accept/reject
- ✅ Available seats update correctly
- ✅ No duplicate requests
- ✅ Proper error handling
- ✅ Clean UI/UX

---

Ready to implement Phase 1? Let's start! 🚀
