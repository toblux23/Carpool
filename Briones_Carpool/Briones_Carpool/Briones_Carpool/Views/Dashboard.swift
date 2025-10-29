import SwiftUI

// MARK: - RequestsView
struct RequestsView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var requests: [RideRequest] = []
    @State private var isLoading = true
    @State private var alertMessage = ""
    @State private var showingAlert = false

    var body: some View {
        VStack {
            if isLoading {
                ProgressView()
            } else if requests.isEmpty {
                Text("No ride requests.")
                    .foregroundColor(.gray)
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        ForEach(requests) { request in
                            RideRequestCard(request: request,
                                            onAccept: { acceptRequest(request) },
                                            onReject: { rejectRequest(request) })
                        }
                    }
                    .padding()
                }
            }
        }
        .onAppear(perform: loadRequests)
        .alert(isPresented: $showingAlert) {
            Alert(title: Text("Request Response"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
    }
    
    func loadRequests() {
        isLoading = true
        Task {
            do {
                let allRequests = try await supabaseService.fetchAllMyRideRequests()
                await MainActor.run {
                    // Filter only pending requests for the main view
                    requests = allRequests.filter { $0.status == .pending }
                    isLoading = false
                    print("✅ Loaded \(requests.count) pending requests")
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to load requests: \(error.localizedDescription)"
                    showingAlert = true
                    isLoading = false
                }
            }
        }
    }
    
    func acceptRequest(_ request: RideRequest) {
        Task {
            do {
                try await supabaseService.acceptRideRequest(requestId: request.id)
                await MainActor.run {
                    // Reload requests to show updated status
                    loadRequests()
                    alertMessage = "Request accepted! Seats updated."
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to accept request: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }

    func rejectRequest(_ request: RideRequest) {
        Task {
            do {
                try await supabaseService.rejectRideRequest(requestId: request.id, reason: nil)
                await MainActor.run {
                    // Reload requests to show updated status
                    loadRequests()
                    alertMessage = "Request rejected."
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to reject request: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }

    func notifyRider(riderId: String, rideId: String, accepted: Bool) {
        // TODO: Implement notifications with Supabase
        print("Notification: Ride request \(accepted ? "accepted" : "rejected") for rider \(riderId)")
    }
}

struct RidesView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var driverRides: [Ride] = []
    @State private var passengerRides: [Ride] = []
    @State private var isLoading = true
    @State private var alertMessage = ""
    @State private var showingAlert = false
    @State private var selectedSegment = 0 // 0 = As Driver, 1 = As Passenger

    var body: some View {
        VStack(spacing: 0) {
            // Segment Control
            Picker("View", selection: $selectedSegment) {
                Text("As Driver").tag(0)
                Text("As Passenger").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
            
            // Content
            if isLoading {
                ProgressView("Loading rides...")
                    .padding()
            } else {
                let currentRides = selectedSegment == 0 ? driverRides : passengerRides
                
                if currentRides.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: selectedSegment == 0 ? "car.fill" : "person.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        Text(selectedSegment == 0 ? "No rides as driver" : "No rides as passenger")
                            .foregroundColor(.gray)
                            .font(.headline)
                        Text(selectedSegment == 0 ? "Create a ride to get started" : "Request a ride to get started")
                            .foregroundColor(.gray)
                            .font(.subheadline)
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(currentRides) { ride in
                                NavigationLink(destination: RideDetailsView(ride: ride)) {
                                    RideCard(
                                        driverName: ride.driverName ?? "Loading...",
                                        driverType: selectedSegment == 0 ? "You (Driver)" : "Driver",
                                        driverImageData: nil,
                                        fromLocation: ride.fromLocation,
                                        toLocation: ride.toLocation,
                                        departureTime: formattedDate(ride.departureTime),
                                        arrivalTime: ride.estimatedArrivalTime != nil ? formattedDate(ride.estimatedArrivalTime!) : "N/A",
                                        travelFee: Int(ride.pricePerSeat),
                                        timeToTravel: formatDuration(from: ride.departureTime, to: ride.estimatedArrivalTime),
                                        showRate: false,
                                        onDelete: selectedSegment == 0 ? {
                                            deleteRide(rideId: ride.id)
                                        } : nil
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding()
                    }
                }
            }
        }
        .onAppear(perform: loadRides)
        .alert(isPresented: $showingAlert) {
            Alert(
                title: Text("Error"),
                message: Text(alertMessage),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    // MARK: - Helper: Date Formatter
    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
    func formatDuration(from start: Date, to end: Date?) -> String {
        guard let end = end else { return "N/A" }
        let duration = end.timeIntervalSince(start)
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
    
    func deleteRide(rideId: UUID) {
        Task {
            do {
                try await supabaseService.deleteRide(rideId: rideId)
                await MainActor.run {
                    driverRides.removeAll { $0.id == rideId }
                    alertMessage = "Ride deleted successfully"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to delete ride: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }

    // MARK: - Load Rides
    func loadRides() {
        guard let currentUserId = supabaseService.currentUser?.id else {
            isLoading = false
            return
        }
        isLoading = true
        
        Task {
            do {
                // Fetch rides where user is driver
                let myDriverRides = try await supabaseService.fetchMyRidesAsDriver()
                
                // Fetch requests MADE BY user as passenger (not requests FOR user's rides)
                let myPassengerRequests = try await supabaseService.fetchMyRequestsAsPassenger()
                let acceptedRequests = myPassengerRequests.filter { $0.status == .accepted }
                
                // Fetch full ride details for accepted requests
                var myPassengerRides: [Ride] = []
                for request in acceptedRequests {
                    if let ride = try? await supabaseService.fetchRideById(rideId: request.rideId) {
                        myPassengerRides.append(ride)
                    }
                }
                
                await MainActor.run {
                    driverRides = myDriverRides
                    passengerRides = myPassengerRides
                    isLoading = false
                    print("✅ Loaded \(driverRides.count) driver rides and \(passengerRides.count) passenger rides")
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to load rides: \(error.localizedDescription)"
                    showingAlert = true
                    isLoading = false
                }
            }
        }
    }


}



struct RideRequestCard: View {
    let request: RideRequest
    let onAccept: () -> Void
    let onReject: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Header with user info
            HStack(spacing: 12) {
                if let data = request.requesterImageData,
                   let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .frame(width: 56, height: 56)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color(.systemGray4), lineWidth: 2))
                } else {
                    ZStack {
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                            .frame(width: 56, height: 56)
                        Image(systemName: "person.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.requesterName ?? "Unknown Rider")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 12))
                        Text(DateFormatter.localizedString(from: request.createdAt, dateStyle: .short, timeStyle: .short))
                            .font(.system(size: 13))
                    }
                    .foregroundColor(.secondary)
                    
                    if request.seatsRequested > 1 {
                        HStack(spacing: 4) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 12))
                            Text("\(request.seatsRequested) seats")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                Spacer()
            }
            
            // Message if exists
            if let message = request.message, !message.isEmpty {
                HStack {
                    Image(systemName: "text.bubble.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                    Text(message)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    Spacer()
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(10)
            }
            
            // Action buttons
            HStack(spacing: 12) {
                Button(action: onReject) {
                    HStack {
                        Image(systemName: "xmark")
                        Text("Reject")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    .background(Color.white)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(red: 128/255, green: 0, blue: 0), lineWidth: 1.5)
                    )
                }
                
                Button(action: onAccept) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Accept")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundColor(.white)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 128/255, green: 0, blue: 0),
                                Color(red: 160/255, green: 0, blue: 0)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(10)
                    .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 4, x: 0, y: 2)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Your existing views with static sample data -

struct SampleReview: Identifiable {
    let id = UUID()
    let reviewerName: String
    let comment: String
    let rating: Int
}

struct ReviewCard: View {
    let review: SampleReview

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(review.reviewerName)
                    .font(.headline)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { index in
                        Image(systemName: index <= review.rating ? "star.fill" : "star")
                            .foregroundColor(.yellow)
                    }
                }
            }
            Text("“\(review.comment)”")
                .font(.body)
                .italic()
                .foregroundColor(.gray)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
    }
}

struct RideCard: View {
    let driverName: String
    let driverType: String
    let driverImageData: Data?
    let fromLocation: String
    let toLocation: String
    let departureTime: String
    let arrivalTime: String
    let travelFee: Int
    let timeToTravel: String
    let showRate: Bool
    var onDelete: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                if let data = driverImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color(.systemGray4), lineWidth: 2))
                } else {
                    ZStack {
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                            .frame(width: 48, height: 48)
                        Image(systemName: "person.fill")
                            .font(.system(size: 20))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text(driverName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    Text(driverType)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let onDelete = onDelete {
                    Button(action: onDelete) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(16)
            
            Divider()
            
            // Route info
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    VStack(spacing: 8) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 10, height: 10)
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 2, height: 30)
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0))
                            .frame(width: 10, height: 10)
                    }
                    
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(fromLocation)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.primary)
                            Text(departureTime)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(toLocation)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.primary)
                            Text(arrivalTime)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                }
            }
            .padding(16)
            
            Divider()
            
            // Price and duration
            HStack(spacing: 0) {
                VStack(spacing: 4) {
                    Text("₱\(travelFee)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    Text("per seat")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 1, height: 40)
                
                VStack(spacing: 4) {
                    Text(timeToTravel)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    Text("duration")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 16)
        }
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

struct RequestCard: View {
    let requesterName: String
    let profileImage: String
    let dateString: String

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(profileImage)
                    .resizable()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color(.systemGray5), lineWidth: 2))
                VStack(alignment: .leading, spacing: 2) {
                    Text(requesterName)
                        .font(.headline)
                    Text("Wants to Ride with You")
                        .font(.subheadline)
                    Text(dateString)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            }
            .padding()
            HStack(spacing: 16) {
                Button("Accept") {}
                    .buttonStyle(PlainButtonStyle())
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Color(red: 128/255, green: 0, blue: 0))
                    .cornerRadius(8)
                Button("Reject") {}
                    .buttonStyle(PlainButtonStyle())
                    .font(.subheadline)
                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(red: 128/255, green: 0, blue: 0), lineWidth: 2)
                    )
            }
        }
        .frame(maxWidth: 320, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 18).stroke(Color(.systemGray4), lineWidth: 1))
        .padding(.vertical, 6)
    }
}

struct ReviewTab: View {
    let receivedReviews = [
        SampleReview(reviewerName: "Alice", comment: "Very safe and courteous driver!", rating: 5),
        SampleReview(reviewerName: "Bob", comment: "Smooth ride and pleasant experience.", rating: 4),
        SampleReview(reviewerName: "You", comment: "The driver arrived late but trip was comfortable.", rating: 3),
        SampleReview(reviewerName: "You", comment: "Great ride, friendly driver.", rating: 5)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Reviews")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.horizontal)
                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))

                VStack(spacing: 12) {
                    ForEach(receivedReviews) { review in
                        ReviewCard(review: review)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
    }
}

// MARK: - Main dashboard view including RequestsView integration with tabs

struct DashboardView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var selectedTab = 0
    @State private var userName: String = "User"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hello, \(userName)")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(selectedTab == 0 ? "Your Rides" : selectedTab == 1 ? "Ride Requests" : "Reviews")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .onAppear {
                    Task {
                        if let profile = try? await supabaseService.getCurrentUserProfile() {
                            await MainActor.run {
                                userName = profile.fullName ?? "User"
                            }
                        }
                    }
                }

                HStack(spacing: 0) {
                    Button(action: { selectedTab = 0 }) {
                        Text("Rides")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(selectedTab == 0 ? Color(red: 128/255, green: 0, blue: 0) : Color(.white))
                            .foregroundColor(selectedTab == 0 ? .white : Color(red: 128/255, green: 0, blue: 0))
                            .cornerRadius(12)
                    }
                    Button(action: { selectedTab = 1 }) {
                        Text("Requests")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(selectedTab == 1 ? Color(red: 128/255, green: 0, blue: 0) : Color(.white))
                            .foregroundColor(selectedTab == 1 ? .white : Color(red: 128/255, green: 0, blue: 0))
                            .cornerRadius(12)
                    }
                    Button(action: { selectedTab = 2 }) {
                        Text("Review")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(selectedTab == 2 ? Color(red: 128/255, green: 0, blue: 0) : Color(.white))
                            .foregroundColor(selectedTab == 2 ? .white : Color(red: 128/255, green: 0, blue: 0))
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 20)

                ScrollView {
                    VStack {
                        switch selectedTab {
                        case 0:
                            RidesView()
                        case 1:
                            RequestsView()
                        case 2:
                            ReviewTab()
                        default:
                            EmptyView()
                        }

                    }
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity)
                }
                Spacer()
            }
            .background(Color.white)
            .edgesIgnoringSafeArea(.bottom)
        }
    }
}

#Preview {
    DashboardView()
}
