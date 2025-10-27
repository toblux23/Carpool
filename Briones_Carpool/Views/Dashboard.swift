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
    @State private var rides: [Ride] = []
    @State private var isLoading = true
    @State private var alertMessage = ""
    @State private var showingAlert = false

    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Loading rides...")
                    .padding()
            } else if rides.isEmpty {
                Text("No rides found.")
                    .foregroundColor(.gray)
                    .padding()
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        ForEach(rides) { ride in
                            NavigationLink(destination: RideDetailsView(ride: ride)) {
                                RideCard(
                                    driverName: ride.driverName ?? "Loading...",
                                    driverType: "Driver",
                                    driverImageData: nil,
                                    fromLocation: ride.fromLocation,
                                    toLocation: ride.toLocation,
                                    departureTime: formattedDate(ride.departureTime),
                                    arrivalTime: ride.estimatedArrivalTime != nil ? formattedDate(ride.estimatedArrivalTime!) : "N/A",
                                    travelFee: Int(ride.pricePerSeat),
                                    timeToTravel: formatDuration(from: ride.departureTime, to: ride.estimatedArrivalTime),
                                    showRate: false,
                                    onDelete: {
                                        deleteRide(rideId: ride.id)
                                    }
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding()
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
                    rides.removeAll { $0.id == rideId }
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
        guard supabaseService.currentUser != nil else {
            isLoading = false
            return
        }
        isLoading = true
        
        Task {
            do {
                // TODO: Fetch user's rides from Supabase (both driver and passenger rides)
                rides = try await supabaseService.fetchMyRidesAsDriver()
                await MainActor.run {
                    isLoading = false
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
        VStack {
            HStack {
                if let data = request.requesterImageData,
                   let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color(.systemGray5), lineWidth: 1))
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .frame(width: 48, height: 48)
                        .foregroundColor(.gray)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.requesterName ?? "Unknown Rider")
                        .font(.headline)
                    Text(DateFormatter.localizedString(from: request.createdAt, dateStyle: .medium, timeStyle: .short))
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            }
            HStack(spacing: 16) {
                Button("Accept", action: onAccept)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Color(red: 128/255, green: 0, blue: 0))
                    .cornerRadius(8)

                Button("Reject", action: onReject)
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
            .padding(.top, 8)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).stroke(Color(.systemGray5), lineWidth: 1))
    }
}

// MARK: - Your existing views with static sample data -

struct Review: Identifiable {
    let id = UUID()
    let reviewerName: String
    let comment: String
    let rating: Int
}

struct ReviewCard: View {
    let review: Review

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
        VStack(spacing: 12) {
            HStack {
                if let data = driverImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color(.systemGray5), lineWidth: 2))
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .frame(width: 40, height: 40)
                        .foregroundColor(.gray)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(driverName)
                        .font(.headline)
                    Text(driverType)
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                Spacer()
                if showRate {
                    Button("Rate") {}
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(red: 128/255, green: 0, blue: 0))
                        .cornerRadius(8)
                } else {
                    if let onDelete = onDelete {
                        Button(action: onDelete) {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.red)
                                .clipShape(Circle())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    Button("Details") {}
                        .buttonStyle(PlainButtonStyle())
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(red: 128/255, green: 0, blue: 0))
                        .cornerRadius(8)

                    Button(action: {}) {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.green)
                            .padding(7)
                            .background(Color(.systemGray6))
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            VStack(spacing: 6) {
                HStack {
                    Image(systemName: "circle.fill")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        .font(.system(size: 10))
                        .padding(.top, 3)
                    Text(fromLocation)
                        .font(.body)
                    Spacer()
                    Text(departureTime)
                        .font(.body)
                        .foregroundColor(.gray)
                }
                HStack {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        .font(.system(size: 12))
                        .padding(.top, 3)
                    Text(toLocation)
                        .font(.body)
                    Spacer()
                    Text(arrivalTime)
                        .font(.body)
                        .foregroundColor(.gray)
                }
            }
            Divider()

            HStack {
                Text("₱\(travelFee)")
                    .font(.headline)
                Spacer()
                Text(timeToTravel)
                    .font(.headline)
            }
            .padding(.vertical, 2)

            HStack {
                Text("Travel Fee")
                    .font(.caption)
                    .foregroundColor(.gray)
                Spacer()
                Text("Time to Travel")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
        .frame(maxWidth: 320, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .padding(.vertical, 6)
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
        Review(reviewerName: "Alice", comment: "Very safe and courteous driver!", rating: 5),
        Review(reviewerName: "Bob", comment: "Smooth ride and pleasant experience.", rating: 4),
        Review(reviewerName: "You", comment: "The driver arrived late but trip was comfortable.", rating: 3),
        Review(reviewerName: "You", comment: "Great ride, friendly driver.", rating: 5)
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
