import Foundation
import Supabase

// MARK: - Error Types
enum AuthError: LocalizedError {
    case invalidInput(String)
    case invalidEmail(String)
    case weakPassword(String)
    case signUpFailed(String)
    case signInFailed(String)
    case profileCreationFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidInput(let message),
             .invalidEmail(let message),
             .weakPassword(let message),
             .signUpFailed(let message),
             .signInFailed(let message),
             .profileCreationFailed(let message):
            return message
        }
    }
}

// MARK: - User Profile Data Model
struct UserProfileData: Codable {
    let id: UUID
    let email: String
    let fullName: String?
    let phoneNumber: String?
    let isDriver: Bool
    let isRider: Bool
    let driverLicense: String?
    let profileImageUrl: String?
    let licenseImageUrl: String?
    let driverStatus: String?
    let bio: String?
    let rating: Double?
    let totalRidesAsDriver: Int?
    let totalRidesAsRider: Int?
    let smokingAllowed: Bool?
    let petsAllowed: Bool?
    
    enum CodingKeys: String, CodingKey {
        case id, email
        case fullName = "full_name"
        case phoneNumber = "phone_number"
        case isDriver = "is_driver"
        case isRider = "is_rider"
        case driverLicense = "driver_license"
        case profileImageUrl = "profile_image_url"
        case licenseImageUrl = "license_image_url"
        case driverStatus = "driver_status"
        case bio, rating
        case totalRidesAsDriver = "total_rides_as_driver"
        case totalRidesAsRider = "total_rides_as_rider"
        case smokingAllowed = "smoking_allowed"
        case petsAllowed = "pets_allowed"
    }
}

// MARK: - Driver Status Enum
enum DriverStatus: String, Codable {
    case none = "none"
    case pending = "pending"
    case verified = "verified"
    case rejected = "rejected"
    
    var displayText: String {
        switch self {
        case .none: return "Not a Driver"
        case .pending: return "Verification Pending"
        case .verified: return "Verified Driver"
        case .rejected: return "Verification Rejected"
        }
    }
    
    var color: String {
        switch self {
        case .none: return "gray"
        case .pending: return "orange"
        case .verified: return "green"
        case .rejected: return "red"
        }
    }
}

// MARK: - Type Aliases for Supabase Types
typealias SupabaseUser = Supabase.User

class SupabaseService: ObservableObject {
    static let shared = SupabaseService()
    
    // Replace with your Supabase project URL and anon key
    private let supabaseURL = URL(string: "https://ctzuqgvlgtlhhfjzbuhk.supabase.co")!
    private let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN0enVxZ3ZsZ3RsaGhmanpidWhrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjAzMDg0NDcsImV4cCI6MjA3NTg4NDQ0N30.LsrW4BiRfSHAwtXNJxTDQnAXbOb1vj54KyiBkLhX9KM"
    
    let client: SupabaseClient
    
    @Published var currentUser: SupabaseUser? = nil
    @Published var isAuthenticated: Bool = false
    @Published var isProfileCompleted: Bool = false
    
    private init() {
        // Configure URLSession with longer timeout for better reliability
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30  // 30 seconds for request
        configuration.timeoutIntervalForResource = 60 // 60 seconds for resource
        configuration.waitsForConnectivity = true     // Wait for network
        
        self.client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey,
            options: SupabaseClientOptions(
                db: SupabaseClientOptions.DatabaseOptions(),
                auth: SupabaseClientOptions.AuthOptions(),
                global: SupabaseClientOptions.GlobalOptions(
                    session: URLSession(configuration: configuration)
                )
            )
        )
        
        // Check if user is already logged in
        Task {
            await checkAuthStatus()
        }
    }
    
    // MARK: - Helper Functions
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPred.evaluate(with: email)
    }
    
    private func saveInitialUserProfile(_ profileData: UserProfileData) async throws {
        do {
            // Use upsert instead of insert to handle cases where profile might already exist
            try await client
                .from("users")
                .upsert(profileData)
                .execute()
            print("✅ Initial profile created for user: \(profileData.email)")
        } catch {
            print("❌ Error creating initial profile: \(error)")
            // Don't throw error for profile creation - user is still authenticated
            // We'll try to create/update profile later during profile setup
            print("⚠️ Continuing without initial profile - will be created during profile setup")
        }
    }
    
    // MARK: - Authentication
    
    func checkAuthStatus() async {
        do {
            let session = try await client.auth.session
            await MainActor.run {
                self.currentUser = session.user
                self.isAuthenticated = true
            }
            await checkProfileCompletion()
        } catch {
            await MainActor.run {
                self.currentUser = nil
                self.isAuthenticated = false
                self.isProfileCompleted = false
            }
        }
    }
    
    func signUp(email: String, password: String) async throws {
        // Validate input
        guard !email.isEmpty && !password.isEmpty else {
            throw AuthError.invalidInput("Email and password cannot be empty")
        }
        
        guard isValidEmail(email) else {
            throw AuthError.invalidEmail("Please enter a valid email address")
        }
        
        guard password.count >= 6 else {
            throw AuthError.weakPassword("Password must be at least 6 characters long")
        }
        
        do {
            let response = try await client.auth.signUp(email: email, password: password)
            
            // response.user is not optional in Supabase Swift SDK v2
            let user = response.user
            
            // Create user profile in database
            let profileData = UserProfileData(
                id: user.id,
                email: user.email ?? email,
                fullName: nil,
                phoneNumber: nil,
                isDriver: false,
                isRider: true,
                driverLicense: nil,
                profileImageUrl: nil,
                licenseImageUrl: nil,
                driverStatus: "none",
                bio: nil,
                rating: 0.0,
                totalRidesAsDriver: 0,
                totalRidesAsRider: 0,
                smokingAllowed: nil,
                petsAllowed: nil
            )
            
            try await saveInitialUserProfile(profileData)
            
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
                self.isProfileCompleted = false
            }
            
            print("✅ Sign up successful for: \(email)")
        } catch let error as AuthError {
            throw error
        } catch {
            print("❌ Sign up error: \(error)")
            throw AuthError.signUpFailed("Failed to create account: \(error.localizedDescription)")
        }
    }
    
    func signIn(email: String, password: String) async throws {
        // Validate input
        guard !email.isEmpty && !password.isEmpty else {
            throw AuthError.invalidInput("Email and password cannot be empty")
        }
        
        guard isValidEmail(email) else {
            throw AuthError.invalidEmail("Please enter a valid email address")
        }
        
        do {
            let response = try await client.auth.signIn(email: email, password: password)
            
            // response.user is not optional in Supabase Swift SDK v2
            let user = response.user
            
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }
            await checkProfileCompletion()
            
            print("✅ Sign in successful for: \(email)")
        } catch let error as AuthError {
            throw error
        } catch {
            print("❌ Sign in error: \(error)")
            throw AuthError.signInFailed("Failed to sign in: \(error.localizedDescription)")
        }
    }
    
    func signOut() async throws {
        try await client.auth.signOut()
        await MainActor.run {
            self.currentUser = nil
            self.isAuthenticated = false
            self.isProfileCompleted = false
        }
    }
    
    // MARK: - Profile Management
    
    private func checkProfileCompletion() async {
        guard let user = currentUser else { return }
        
        do {
            let response: [UserProfileData] = try await client
                .from("users")
                .select()
                .eq("id", value: user.id.uuidString)
                .execute()
                .value
            
            if let profile = response.first {
                let isCompleted = profile.fullName != nil && profile.phoneNumber != nil
                await MainActor.run {
                    self.isProfileCompleted = isCompleted
                }
                print("✅ Profile completion check: \(isCompleted)")
            } else {
                await MainActor.run {
                    self.isProfileCompleted = false
                }
            }
        } catch {
            print("❌ Error checking profile completion: \(error)")
            await MainActor.run {
                self.isProfileCompleted = false
            }
        }
    }
    
    func saveProfile(fullName: String, phoneNumber: String, isDriver: Bool, isRider: Bool, driverLicense: String? = nil, licenseImageUrl: String? = nil) async throws {
        guard let user = currentUser else { 
            throw AuthError.profileCreationFailed("No authenticated user")
        }
        
        // Validate input
        guard !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AuthError.profileCreationFailed("Full name cannot be empty")
        }
        
        guard !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AuthError.profileCreationFailed("Phone number cannot be empty")
        }
        
        if isDriver {
            guard let license = driverLicense, !license.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AuthError.profileCreationFailed("Driver license number is required for drivers")
            }
        }
        
        do {
            // Determine driver status based on license image
            let driverStatus: String
            if isDriver && licenseImageUrl != nil {
                driverStatus = "pending" // Pending verification if driver with license image
            } else if isDriver {
                driverStatus = "none" // Driver but no license image yet
            } else {
                driverStatus = "none" // Not a driver
            }
            
            // Create updated profile data
            let profileData = UserProfileData(
                id: user.id,
                email: user.email ?? "",
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                phoneNumber: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                isDriver: isDriver,
                isRider: isRider,
                driverLicense: isDriver ? driverLicense?.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
                profileImageUrl: nil,
                licenseImageUrl: licenseImageUrl,
                driverStatus: driverStatus,
                bio: nil,
                rating: 0.0,
                totalRidesAsDriver: 0,
                totalRidesAsRider: 0,
                smokingAllowed: nil,
                petsAllowed: nil
            )
            
            // Use upsert to insert or update profile in Supabase database
            try await client
                .from("users")
                .upsert(profileData)
                .execute()
            
            print("✅ Profile saved for user: \(profileData.fullName ?? "Unknown") - Status: \(driverStatus)")
            
            await MainActor.run {
                self.isProfileCompleted = true
            }
        } catch {
            throw AuthError.profileCreationFailed("Failed to save profile: \(error.localizedDescription)")
        }
    }
    
    func getCurrentUserProfile() async throws -> UserProfileData? {
        guard let userId = currentUser?.id else { return nil }
        
        let response: [UserProfileData] = try await client
            .from("users")
            .select()
            .eq("id", value: userId.uuidString)
            .execute()
            .value
        
        return response.first
    }
    
    func updateProfileImages(profileImageUrl: String?, licenseImageUrl: String?) async throws {
        guard let userId = currentUser?.id else { 
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        struct ImageUpdate: Codable {
            let profileImageUrl: String?
            let licenseImageUrl: String?
            
            enum CodingKeys: String, CodingKey {
                case profileImageUrl = "profile_image_url"
                case licenseImageUrl = "license_image_url"
            }
        }
        
        let updateData = ImageUpdate(
            profileImageUrl: profileImageUrl,
            licenseImageUrl: licenseImageUrl
        )
        
        try await client
            .from("users")
            .update(updateData)
            .eq("id", value: userId)
            .execute()
    }
    
    // MARK: - Storage (Images)
    
    func uploadImage(_ imageData: Data, bucket: String, path: String) async throws -> String {
        do {
            // Upload image to Supabase storage
            try await client.storage
                .from(bucket)
                .upload(path: path, file: imageData, options: FileOptions(contentType: "image/jpeg"))
            
            // Get public URL
            let publicURL = try client.storage
                .from(bucket)
                .getPublicURL(path: path)
            
            print("✅ Image uploaded successfully: \(publicURL)")
            return publicURL.absoluteString
        } catch {
            print("❌ Error uploading image: \(error)")
            throw error
        }
    }
    
    // MARK: - Rides Management
    
    func createRide(_ request: CreateRideRequest) async throws -> Ride {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            let response: Ride = try await client
                .from("rides")
                .insert(request)
                .select()
                .single()
                .execute()
                .value
            
            print("✅ Ride created: \(response.fromLocation) → \(response.toLocation)")
            return response
        } catch {
            print("❌ Error creating ride: \(error)")
            throw error
        }
    }
    
    func fetchAvailableRides(from: String? = nil, to: String? = nil) async throws -> [Ride] {
        do {
            // First, try to fetch ALL rides to debug
            print("🔍 Fetching all rides from database...")
            let allRidesDebug: [Ride] = try await client
                .from("rides")
                .select()
                .execute()
                .value
            print("📊 Total rides in database: \(allRidesDebug.count)")
            
            // Log each ride's status and departure time
            for ride in allRidesDebug {
                print("  - Ride: \(ride.fromLocation) → \(ride.toLocation)")
                print("    Status: \(ride.status.rawValue)")
                print("    Departure: \(ride.departureTime)")
                print("    Driver ID: \(ride.driverId)")
            }
            
            // Fetch rides with less restrictive filters
            // Remove the departure_time filter to see all rides regardless of time
            var allRides: [Ride] = try await client
                .from("rides")
                .select()
                .order("departure_time", ascending: true)
                .execute()
                .value
            
            print("📊 Rides fetched (no filters): \(allRides.count)")
            
            // Filter out only cancelled/completed rides, keep scheduled and pending
            allRides = allRides.filter { ride in
                ride.status != .cancelled && ride.status != .completed
            }
            
            print("📊 Rides after status filter: \(allRides.count)")
            
            // Populate driver info for each ride
            var ridesWithDriverInfo: [Ride] = []
            for ride in allRides {
                do {
                    let driverProfile: [UserProfileData] = try await client
                        .from("users")
                        .select()
                        .eq("id", value: ride.driverId.uuidString)
                        .execute()
                        .value
                    
                    if let driver = driverProfile.first {
                        var updatedRide = ride
                        updatedRide.driverName = driver.fullName
                        updatedRide.driverRating = driver.rating
                        updatedRide.driverImageUrl = driver.profileImageUrl
                        ridesWithDriverInfo.append(updatedRide)
                        print("  ✅ Added ride with driver: \(driver.fullName ?? "Unknown")")
                    } else {
                        ridesWithDriverInfo.append(ride)
                        print("  ⚠️ No driver found for ride \(ride.id)")
                    }
                } catch {
                    print("⚠️ Could not fetch driver info for ride \(ride.id): \(error)")
                    ridesWithDriverInfo.append(ride)
                }
            }
            
            // Filter on client side if search terms provided
            if let from = from, !from.isEmpty {
                ridesWithDriverInfo = ridesWithDriverInfo.filter { ride in
                    ride.fromLocation.localizedCaseInsensitiveContains(from)
                }
            }
            
            if let to = to, !to.isEmpty {
                ridesWithDriverInfo = ridesWithDriverInfo.filter { ride in
                    ride.toLocation.localizedCaseInsensitiveContains(to)
                }
            }
            
            print("✅ Fetched \(ridesWithDriverInfo.count) available rides")
            return ridesWithDriverInfo
        } catch {
            print("❌ Error fetching rides: \(error)")
            throw error
        }
    }
    
    func fetchMyRidesAsDriver() async throws -> [Ride] {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            var rides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("driver_id", value: user.id.uuidString)
                .order("departure_time", ascending: false)
                .execute()
                .value
            
            // Populate driver info (current user's info)
            if let profile = try? await getCurrentUserProfile() {
                rides = rides.map { ride in
                    var updatedRide = ride
                    updatedRide.driverName = profile.fullName
                    updatedRide.driverRating = profile.rating
                    updatedRide.driverImageUrl = profile.profileImageUrl
                    return updatedRide
                }
            }
            
            print("✅ Fetched \(rides.count) rides as driver")
            return rides
        } catch {
            print("❌ Error fetching driver rides: \(error)")
            throw error
        }
    }
    
    func fetchRideById(rideId: UUID) async throws -> Ride {
        do {
            var ride: Ride = try await client
                .from("rides")
                .select()
                .eq("id", value: rideId.uuidString)
                .single()
                .execute()
                .value
            
            // Fetch driver info
            if let driverProfile: UserProfile = try? await client
                .from("users")
                .select()
                .eq("id", value: ride.driverId.uuidString)
                .single()
                .execute()
                .value {
                ride.driverName = driverProfile.fullName
                ride.driverRating = driverProfile.rating
                ride.driverImageUrl = driverProfile.profileImageUrl
            }
            
            print("✅ Fetched ride by ID: \(rideId)")
            return ride
        } catch {
            print("❌ Error fetching ride by ID: \(error)")
            throw error
        }
    }
    
    func deleteRide(rideId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            try await client
                .from("rides")
                .delete()
                .eq("id", value: rideId.uuidString)
                .eq("driver_id", value: user.id.uuidString)
                .execute()
            
            print("✅ Ride deleted successfully")
        } catch {
            print("❌ Error deleting ride: \(error)")
            throw error
        }
    }
    
    // MARK: - Ride Status Management
    
    func startRide(rideId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        struct StatusUpdate: Codable {
            let status: String
        }
        
        do {
            // Update ride status to in_progress
            try await client
                .from("rides")
                .update(StatusUpdate(status: "in_progress"))
                .eq("id", value: rideId.uuidString)
                .eq("driver_id", value: user.id.uuidString)
                .execute()
            
            print("✅ Ride started successfully")
            
            // Notify all accepted passengers
            let passengers = try await fetchRidePassengers(rideId: rideId)
            for passenger in passengers {
                try? await createNotification(
                    userId: passenger.riderId,
                    type: .rideUpdated,
                    title: "Ride Started! 🚗",
                    message: "Your ride has started. Have a safe trip!",
                    relatedRideId: rideId
                )
            }
        } catch {
            print("❌ Error starting ride: \(error)")
            throw error
        }
    }
    
    func notifyPassengersAtPickup(rideId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // Get all accepted passengers
            let passengers = try await fetchRidePassengers(rideId: rideId)
            
            // Notify each passenger
            for passenger in passengers {
                try? await createNotification(
                    userId: passenger.riderId,
                    type: .rideReminder,
                    title: "Driver at Pickup Location! 🚗",
                    message: "Your driver has arrived at the pickup location. Please head out!",
                    relatedRideId: rideId,
                    relatedRequestId: passenger.id
                )
            }
            
            print("✅ Notified \(passengers.count) passengers at pickup location")
        } catch {
            print("❌ Error notifying passengers: \(error)")
            throw error
        }
    }
    
    func completeRide(rideId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        struct StatusUpdate: Codable {
            let status: String
        }
        
        do {
            // Get ride details first
            let rides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("id", value: rideId.uuidString)
                .execute()
                .value
            
            guard let ride = rides.first else {
                throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Ride not found"])
            }
            
            // Update ride status to completed
            try await client
                .from("rides")
                .update(StatusUpdate(status: "completed"))
                .eq("id", value: rideId.uuidString)
                .eq("driver_id", value: user.id.uuidString)
                .execute()
            
            print("✅ Ride completed successfully")
            
            // Update driver's total rides count
            try? await incrementDriverRideCount(driverId: ride.driverId)
            
            // Get all accepted passengers and update their ride counts
            let passengers = try await fetchRidePassengers(rideId: rideId)
            for passenger in passengers {
                // Update passenger's ride count
                try? await incrementPassengerRideCount(passengerId: passenger.riderId)
                
                // Notify passenger
                try? await createNotification(
                    userId: passenger.riderId,
                    type: .rideUpdated,
                    title: "Ride Completed! ✅",
                    message: "Your ride has been completed. Tap to rate your experience!",
                    relatedRideId: rideId,
                    relatedRequestId: passenger.id
                )
            }
        } catch {
            print("❌ Error completing ride: \(error)")
            throw error
        }
    }
    
    func incrementDriverRideCount(driverId: UUID) async throws {
        struct RideCountUpdate: Codable {
            let totalRidesAsDriver: Int
            
            enum CodingKeys: String, CodingKey {
                case totalRidesAsDriver = "total_rides_as_driver"
            }
        }
        
        do {
            // Get current count
            let users: [UserProfile] = try await client
                .from("users")
                .select()
                .eq("id", value: driverId.uuidString)
                .execute()
                .value
            
            guard let user = users.first else { return }
            
            let newCount = (user.totalRidesAsDriver ?? 0) + 1
            
            // Update count
            try await client
                .from("users")
                .update(RideCountUpdate(totalRidesAsDriver: newCount))
                .eq("id", value: driverId.uuidString)
                .execute()
            
            print("✅ Driver ride count updated to \(newCount)")
        } catch {
            print("❌ Error updating driver ride count: \(error)")
            throw error
        }
    }
    
    func incrementPassengerRideCount(passengerId: UUID) async throws {
        struct RideCountUpdate: Codable {
            let totalRidesAsRider: Int
            
            enum CodingKeys: String, CodingKey {
                case totalRidesAsRider = "total_rides_as_rider"
            }
        }
        
        do {
            // Get current count
            let users: [UserProfile] = try await client
                .from("users")
                .select()
                .eq("id", value: passengerId.uuidString)
                .execute()
                .value
            
            guard let user = users.first else { return }
            
            let newCount = (user.totalRidesAsRider ?? 0) + 1
            
            // Update count
            try await client
                .from("users")
                .update(RideCountUpdate(totalRidesAsRider: newCount))
                .eq("id", value: passengerId.uuidString)
                .execute()
            
            print("✅ Passenger ride count updated to \(newCount)")
        } catch {
            print("❌ Error updating passenger ride count: \(error)")
            throw error
        }
    }
    
    func cancelRide(rideId: UUID, reason: String?) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        struct StatusUpdate: Codable {
            let status: String
        }
        
        do {
            // Update ride status to cancelled
            try await client
                .from("rides")
                .update(StatusUpdate(status: "cancelled"))
                .eq("id", value: rideId.uuidString)
                .eq("driver_id", value: user.id.uuidString)
                .execute()
            
            print("✅ Ride cancelled successfully")
            
            // Notify all passengers (both pending and accepted)
            let allRequests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .execute()
                .value
            
            for request in allRequests {
                let reasonText = reason != nil ? " Reason: \(reason!)" : ""
                try? await createNotification(
                    userId: request.riderId,
                    type: .rideCancelled,
                    title: "Ride Cancelled 🚫",
                    message: "The ride has been cancelled by the driver.\(reasonText)",
                    relatedRideId: rideId
                )
            }
        } catch {
            print("❌ Error cancelling ride: \(error)")
            throw error
        }
    }
    
    // MARK: - Ride Requests Management
    
    func requestRide(rideId: UUID, seatsRequested: Int, message: String?) async throws -> RideRequest {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // 1. Check if request already exists
            let existingRequests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .eq("rider_id", value: user.id.uuidString)
                .execute()
                .value
            
            if !existingRequests.isEmpty {
                throw NSError(domain: "SupabaseService", code: -1, 
                            userInfo: [NSLocalizedDescriptionKey: "You have already requested this ride"])
            }
            
            // 2. Get ride details to check seats and calculate price
            let rides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("id", value: rideId.uuidString)
                .execute()
                .value
            
            guard let ride = rides.first else {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Ride not found"])
            }
            
            // 3. Check if enough seats available
            if ride.availableSeats < seatsRequested {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Not enough seats available"])
            }
            
            // 4. Check if user is trying to request their own ride
            if ride.driverId == user.id {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "You cannot request your own ride"])
            }
            
            // 5. Calculate total price
            let totalPrice = ride.pricePerSeat * Double(seatsRequested)
            
            // 6. Create request
            let requestData = CreateRideRequestData(
                rideId: rideId,
                riderId: user.id,
                seatsRequested: seatsRequested,
                message: message,
                totalPrice: totalPrice,
                status: "pending"
            )
            
            let createdRequest: RideRequest = try await client
                .from("ride_requests")
                .insert(requestData)
                .select()
                .single()
                .execute()
                .value
            
            print("✅ Ride request created: \(createdRequest.id)")
            
            // 7. Send notification to driver
            if let profile = try? await getCurrentUserProfile() {
                try? await createNotification(
                    userId: ride.driverId,
                    type: .rideRequest,
                    title: "New Ride Request! 🚗",
                    message: "\(profile.fullName ?? "Someone") wants to join your ride from \(ride.fromLocation) to \(ride.toLocation)",
                    relatedRideId: rideId,
                    relatedRequestId: createdRequest.id
                )
            }
            
            return createdRequest
        } catch {
            print("❌ Error requesting ride: \(error)")
            throw error
        }
    }
    
    func cancelRideRequest(requestId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // Delete the request (only if user owns it - RLS handles this)
            try await client
                .from("ride_requests")
                .delete()
                .eq("id", value: requestId.uuidString)
                .eq("rider_id", value: user.id.uuidString)
                .execute()
            
            print("✅ Ride request cancelled: \(requestId)")
        } catch {
            print("❌ Error cancelling ride request: \(error)")
            throw error
        }
    }
    
    func fetchMyRideRequests() async throws -> [RideRequest] {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            let requests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("rider_id", value: user.id.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            print("✅ Fetched \(requests.count) ride requests")
            return requests
        } catch {
            print("❌ Error fetching ride requests: \(error)")
            throw error
        }
    }
    
    func checkIfRideRequested(rideId: UUID) async throws -> RideRequest? {
        guard let user = currentUser else { return nil }
        
        do {
            let requests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .eq("rider_id", value: user.id.uuidString)
                .execute()
                .value
            
            return requests.first
        } catch {
            print("⚠️ Error checking ride request: \(error)")
            return nil
        }
    }
    
    func fetchRideRequests(for rideId: UUID) async throws -> [RideRequest] {
        guard currentUser != nil else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            var requests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            // Populate requester info for each request
            var requestsWithUserInfo: [RideRequest] = []
            for request in requests {
                do {
                    let userProfile: [UserProfileData] = try await client
                        .from("users")
                        .select()
                        .eq("id", value: request.riderId.uuidString)
                        .execute()
                        .value
                    
                    if let user = userProfile.first {
                        var updatedRequest = request
                        updatedRequest.requesterName = user.fullName
                        updatedRequest.requesterImageUrl = user.profileImageUrl
                        requestsWithUserInfo.append(updatedRequest)
                    } else {
                        requestsWithUserInfo.append(request)
                    }
                } catch {
                    print("⚠️ Could not fetch user info for request \(request.id)")
                    requestsWithUserInfo.append(request)
                }
            }
            
            print("✅ Fetched \(requestsWithUserInfo.count) requests for ride")
            return requestsWithUserInfo
        } catch {
            print("❌ Error fetching ride requests: \(error)")
            throw error
        }
    }
    
    // Fetch requests FOR rides the user created (as driver)
    func fetchAllMyRideRequests() async throws -> [RideRequest] {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // Get all rides created by this driver
            let myRides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("driver_id", value: user.id.uuidString)
                .execute()
                .value
            
            let rideIds = myRides.map { $0.id.uuidString }
            
            if rideIds.isEmpty {
                return []
            }
            
            // Get all requests for these rides
            var allRequests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .in("ride_id", values: rideIds)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            // Populate requester info
            var requestsWithUserInfo: [RideRequest] = []
            for request in allRequests {
                do {
                    let userProfile: [UserProfileData] = try await client
                        .from("users")
                        .select()
                        .eq("id", value: request.riderId.uuidString)
                        .execute()
                        .value
                    
                    if let user = userProfile.first {
                        var updatedRequest = request
                        updatedRequest.requesterName = user.fullName
                        updatedRequest.requesterImageUrl = user.profileImageUrl
                        requestsWithUserInfo.append(updatedRequest)
                    } else {
                        requestsWithUserInfo.append(request)
                    }
                } catch {
                    print("⚠️ Could not fetch user info for request \(request.id)")
                    requestsWithUserInfo.append(request)
                }
            }
            
            print("✅ Fetched \(requestsWithUserInfo.count) total requests for driver")
            return requestsWithUserInfo
        } catch {
            print("❌ Error fetching all ride requests: \(error)")
            throw error
        }
    }
    
    // Fetch requests MADE BY the user (as passenger)
    func fetchMyRequestsAsPassenger() async throws -> [RideRequest] {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // Get all requests made by this user as a passenger
            let myRequests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("rider_id", value: user.id.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            print("✅ Fetched \(myRequests.count) requests as passenger")
            return myRequests
        } catch {
            print("❌ Error fetching passenger requests: \(error)")
            throw error
        }
    }
    
    func acceptRideRequest(requestId: UUID) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // 1. Get the request details
            let requests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("id", value: requestId.uuidString)
                .execute()
                .value
            
            guard let request = requests.first else {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Request not found"])
            }
            
            // 2. Get the ride to verify driver and check seats
            let rides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("id", value: request.rideId.uuidString)
                .execute()
                .value
            
            guard let ride = rides.first else {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Ride not found"])
            }
            
            // 3. Verify user is the driver
            if ride.driverId != user.id {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "You are not the driver of this ride"])
            }
            
            // 4. Check if enough seats available
            if ride.availableSeats < request.seatsRequested {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Not enough seats available"])
            }
            
            // 5. Update request status to accepted
            struct StatusUpdate: Codable {
                let status: String
            }
            
            try await client
                .from("ride_requests")
                .update(StatusUpdate(status: "accepted"))
                .eq("id", value: requestId.uuidString)
                .execute()
            
            // 6. Decrease available seats in ride
            struct SeatsUpdate: Codable {
                let availableSeats: Int
                
                enum CodingKeys: String, CodingKey {
                    case availableSeats = "available_seats"
                }
            }
            
            let newAvailableSeats = ride.availableSeats - request.seatsRequested
            try await client
                .from("rides")
                .update(SeatsUpdate(availableSeats: newAvailableSeats))
                .eq("id", value: request.rideId.uuidString)
                .execute()
            
            print("✅ Request accepted. Available seats: \(ride.availableSeats) → \(newAvailableSeats)")
            
            // 7. Send notification to rider
            try? await createNotification(
                userId: request.riderId,
                type: .requestAccepted,
                title: "Ride Request Accepted! 🎉",
                message: "Your request for \(ride.fromLocation) → \(ride.toLocation) has been accepted!",
                relatedRideId: ride.id,
                relatedRequestId: requestId
            )
        } catch {
            print("❌ Error accepting request: \(error)")
            throw error
        }
    }
    
    func rejectRideRequest(requestId: UUID, reason: String?) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            // 1. Get the request to verify
            let requests: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("id", value: requestId.uuidString)
                .execute()
                .value
            
            guard let request = requests.first else {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Request not found"])
            }
            
            // 2. Get the ride to verify driver
            let rides: [Ride] = try await client
                .from("rides")
                .select()
                .eq("id", value: request.rideId.uuidString)
                .execute()
                .value
            
            guard let ride = rides.first else {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Ride not found"])
            }
            
            // 3. Verify user is the driver
            if ride.driverId != user.id {
                throw NSError(domain: "SupabaseService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "You are not the driver of this ride"])
            }
            
            // 4. Update request status to rejected
            struct RejectUpdate: Codable {
                let status: String
                let rejectionReason: String?
                
                enum CodingKeys: String, CodingKey {
                    case status
                    case rejectionReason = "rejection_reason"
                }
            }
            
            try await client
                .from("ride_requests")
                .update(RejectUpdate(status: "rejected", rejectionReason: reason))
                .eq("id", value: requestId.uuidString)
                .execute()
             
            print("✅ Request rejected")
            
            // 5. Send notification to rider
            let reasonText = reason != nil ? " Reason: \(reason!)" : ""
            try? await createNotification(
                userId: request.riderId,
                type: .requestRejected,
                title: "Ride Request Declined",
                message: "Your request for \(ride.fromLocation) → \(ride.toLocation) was declined.\(reasonText)",
                relatedRideId: ride.id,
                relatedRequestId: requestId
            )
        } catch {
            print("❌ Error rejecting request: \(error)")
            throw error
        }
    }
    
    func fetchRidePassengers(rideId: UUID) async throws -> [RideRequest] {
        do {
            // Get all ACCEPTED requests for this ride
            var passengers: [RideRequest] = try await client
                .from("ride_requests")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .eq("status", value: "accepted")
                .order("created_at", ascending: true)
                .execute()
                .value
            
            // Populate passenger info for each request
            var passengersWithUserInfo: [RideRequest] = []
            for passenger in passengers {
                do {
                    let userProfile: [UserProfileData] = try await client
                        .from("users")
                        .select()
                        .eq("id", value: passenger.riderId.uuidString)
                        .execute()
                        .value
                    
                    if let user = userProfile.first {
                        var updatedPassenger = passenger
                        updatedPassenger.requesterName = user.fullName
                        updatedPassenger.requesterImageUrl = user.profileImageUrl
                        passengersWithUserInfo.append(updatedPassenger)
                    } else {
                        passengersWithUserInfo.append(passenger)
                    }
                } catch {
                    print("⚠️ Could not fetch user info for passenger \(passenger.id)")
                    passengersWithUserInfo.append(passenger)
                }
            }
            
            print("✅ Fetched \(passengersWithUserInfo.count) passengers for ride")
            return passengersWithUserInfo
        } catch {
            print("❌ Error fetching passengers: \(error)")
            throw error
        }
    }
    
    // MARK: - Notifications Management
    
    func createNotification(userId: UUID, type: NotificationType, title: String, message: String, relatedRideId: UUID? = nil, relatedRequestId: UUID? = nil) async throws {
        do {
            let notificationData = CreateNotificationData(
                userId: userId,
                type: type.rawValue,
                title: title,
                message: message,
                relatedRideId: relatedRideId,
                relatedRequestId: relatedRequestId
            )
            
            try await client
                .from("notifications")
                .insert(notificationData)
                .execute()
            
            print("✅ Notification created for user: \(userId)")
        } catch {
            print("❌ Error creating notification: \(error)")
            // Don't throw - notifications are non-critical
        }
    }
    
    func fetchMyNotifications() async throws -> [AppNotification] {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            let notifications: [AppNotification] = try await client
                .from("notifications")
                .select()
                .eq("user_id", value: user.id.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            print("✅ Fetched \(notifications.count) notifications")
            return notifications
        } catch {
            print("❌ Error fetching notifications: \(error)")
            throw error
        }
    }
    
    func fetchUnreadNotificationsCount() async throws -> Int {
        guard let user = currentUser else { return 0 }
        
        do {
            let notifications: [AppNotification] = try await client
                .from("notifications")
                .select()
                .eq("user_id", value: user.id.uuidString)
                .eq("is_read", value: false)
                .execute()
                .value
            
            return notifications.count
        } catch {
            print("❌ Error fetching unread count: \(error)")
            return 0
        }
    }
    
    func markNotificationAsRead(notificationId: UUID) async throws {
        struct ReadUpdate: Codable {
            let isRead: Bool
            
            enum CodingKeys: String, CodingKey {
                case isRead = "is_read"
            }
        }
        
        do {
            try await client
                .from("notifications")
                .update(ReadUpdate(isRead: true))
                .eq("id", value: notificationId.uuidString)
                .execute()
            
            print("✅ Notification marked as read")
        } catch {
            print("❌ Error marking notification as read: \(error)")
            throw error
        }
    }
    
    func markAllNotificationsAsRead() async throws {
        guard let user = currentUser else { return }
        
        struct ReadUpdate: Codable {
            let isRead: Bool
            
            enum CodingKeys: String, CodingKey {
                case isRead = "is_read"
            }
        }
        
        do {
            try await client
                .from("notifications")
                .update(ReadUpdate(isRead: true))
                .eq("user_id", value: user.id.uuidString)
                .eq("is_read", value: false)
                .execute()
            
            print("✅ All notifications marked as read")
        } catch {
            print("❌ Error marking all notifications as read: \(error)")
            throw error
        }
    }
    
    func deleteNotification(notificationId: UUID) async throws {
        do {
            try await client
                .from("notifications")
                .delete()
                .eq("id", value: notificationId.uuidString)
                .execute()
            
            print("✅ Notification deleted")
        } catch {
            print("❌ Error deleting notification: \(error)")
            throw error
        }
    }
    
    // MARK: - Reviews
    
    func submitReview(
        rideId: UUID,
        revieweeId: UUID,
        rating: Int,
        comment: String?,
        punctualityRating: Int,
        communicationRating: Int,
        cleanlinessRating: Int
    ) async throws {
        guard let user = currentUser else {
            throw NSError(domain: "SupabaseService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        do {
            let reviewRequest = CreateReviewRequest(
                rideId: rideId,
                reviewerId: user.id,
                revieweeId: revieweeId,
                rating: rating,
                comment: comment?.isEmpty == true ? nil : comment,
                punctualityRating: punctualityRating,
                communicationRating: communicationRating,
                cleanlinessRating: cleanlinessRating
            )
            
            try await client
                .from("reviews")
                .insert(reviewRequest)
                .execute()
            
            print("✅ Review submitted successfully")
            print("🔥 Ride and driver ratings will update automatically via database triggers")
            
        } catch {
            print("❌ Error submitting review: \(error)")
            throw error
        }
    }
    
    // REMOVED: updateDriverRating() - Now handled by database triggers
    // Trigger 1: update_ride_rating_on_review() - Updates ride.rating when review inserted
    // Trigger 2: update_driver_rating_from_rides() - Updates users.rating from all ride ratings
    
    func fetchReviewsForDriver(driverId: UUID) async throws -> [Review] {
        do {
            let reviews: [Review] = try await client
                .from("reviews")
                .select()
                .eq("reviewee_id", value: driverId.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value
            
            print("✅ Fetched \(reviews.count) reviews for driver")
            return reviews
        } catch {
            print("❌ Error fetching reviews: \(error)")
            throw error
        }
    }
    
    func checkIfReviewExists(rideId: UUID, reviewerId: UUID) async throws -> Bool {
        do {
            let reviews: [Review] = try await client
                .from("reviews")
                .select()
                .eq("ride_id", value: rideId.uuidString)
                .eq("reviewer_id", value: reviewerId.uuidString)
                .execute()
                .value
            
            return !reviews.isEmpty
        } catch {
            print("❌ Error checking review: \(error)")
            return false
        }
    }
}

// MARK: - Internal Supabase Data Models

struct SupabaseRideData: Codable {
    let id: UUID?
    let driverId: UUID
    let fromLocation: String
    let toLocation: String
    let departureTime: String
    let arrivalTime: String
    let travelFee: Int
    let seatsAvailable: Int
    let timeToTravel: String
    let createdAt: Date?
    let driver: UserProfile?
    
    enum CodingKeys: String, CodingKey {
        case id
        case driverId = "driver_id"
        case fromLocation = "from_location"
        case toLocation = "to_location"
        case departureTime = "departure_time"
        case arrivalTime = "arrival_time"
        case travelFee = "travel_fee"
        case seatsAvailable = "seats_available"
        case timeToTravel = "time_to_travel"
        case createdAt = "created_at"
        case driver = "users"
    }
}

struct SupabaseRideRequest: Codable {
    let id: UUID?
    let rideId: UUID
    let riderId: UUID
    let status: String
    let requestedAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case rideId = "ride_id"
        case riderId = "rider_id"
        case status
        case requestedAt = "requested_at"
    }
}
