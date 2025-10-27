import SwiftUI

struct RideHistoryView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var rides: [Ride] = []
    @State private var requests: [RideRequest] = []
    @State private var isLoading = true
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Tab Selector
                tabSelector
                
                if isLoading {
                    Spacer()
                    ProgressView("Loading history...")
                        .progressViewStyle(CircularProgressViewStyle(tint: Color(red: 128/255, green: 0, blue: 0)))
                    Spacer()
                } else {
                    if selectedTab == 0 {
                        // As Driver
                        driverHistoryView
                    } else {
                        // As Rider
                        riderHistoryView
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Ride History")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadHistory()
            }
        }
    }
    
    // MARK: - Tab Selector
    private var tabSelector: some View {
        HStack(spacing: 0) {
            Button(action: { selectedTab = 0 }) {
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "car.fill")
                        Text("As Driver")
                    }
                    .font(.system(size: 15, weight: selectedTab == 0 ? .semibold : .regular))
                    .foregroundColor(selectedTab == 0 ? Color(red: 128/255, green: 0, blue: 0) : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    
                    Rectangle()
                        .fill(selectedTab == 0 ? Color(red: 128/255, green: 0, blue: 0) : Color.clear)
                        .frame(height: 3)
                }
            }
            
            Button(action: { selectedTab = 1 }) {
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                        Text("As Rider")
                    }
                    .font(.system(size: 15, weight: selectedTab == 1 ? .semibold : .regular))
                    .foregroundColor(selectedTab == 1 ? Color(red: 128/255, green: 0, blue: 0) : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    
                    Rectangle()
                        .fill(selectedTab == 1 ? Color(red: 128/255, green: 0, blue: 0) : Color.clear)
                        .frame(height: 3)
                }
            }
        }
        .background(Color.white)
    }
    
    // MARK: - Driver History View
    private var driverHistoryView: some View {
        Group {
            if rides.isEmpty {
                emptyStateView(
                    icon: "car",
                    title: "No Rides Yet",
                    message: "Rides you create will appear here"
                )
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(rides) { ride in
                            NavigationLink(destination: RideDetailsView(ride: ride)) {
                                DriverRideHistoryCard(ride: ride)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(16)
                }
            }
        }
    }
    
    // MARK: - Rider History View
    private var riderHistoryView: some View {
        Group {
            if requests.isEmpty {
                emptyStateView(
                    icon: "person.fill",
                    title: "No Requests Yet",
                    message: "Rides you request will appear here"
                )
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(requests) { request in
                            RiderRequestHistoryCard(request: request)
                        }
                    }
                    .padding(16)
                }
            }
        }
    }
    
    // MARK: - Empty State
    private func emptyStateView(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))
            
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.primary)
            
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Helper Functions
    func loadHistory() {
        isLoading = true
        let service = supabaseService
        Task {
            do {
                async let driverRides = service.fetchMyRidesAsDriver()
                async let riderRequests = service.fetchMyRideRequests()
                
                let (fetchedRides, fetchedRequests) = try await (driverRides, riderRequests)
                
                await MainActor.run {
                    rides = fetchedRides
                    requests = fetchedRequests
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                }
                print("⚠️ Failed to load history: \(error)")
            }
        }
    }
}

// MARK: - Driver Ride History Card
struct DriverRideHistoryCard: View {
    let ride: Ride
    
    private var statusColor: Color {
        switch ride.status {
        case .scheduled: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.fromLocation)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down")
                            .font(.system(size: 10))
                        Text(ride.toLocation)
                            .font(.system(size: 14))
                    }
                    .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(ride.status.displayText)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.15))
                        .cornerRadius(6)
                    
                    Text("₱\(Int(ride.pricePerSeat))")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                }
            }
            
            Divider()
            
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                    Text(formatDate(ride.departureTime))
                }
                .font(.caption)
                .foregroundColor(.secondary)
                
                Spacer()
                
                HStack(spacing: 6) {
                    Image(systemName: "person.2.fill")
                    Text("\(ride.totalSeats - ride.availableSeats)/\(ride.totalSeats)")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Rider Request History Card
struct RiderRequestHistoryCard: View {
    let request: RideRequest
    
    private var statusColor: Color {
        switch request.status {
        case .pending: return .orange
        case .accepted: return .green
        case .rejected: return .red
        case .cancelled: return .gray
        }
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ride Request")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    if let name = request.requesterName {
                        Text("Driver: \(name)")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(request.status.displayText)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.15))
                        .cornerRadius(6)
                    
                    if let price = request.totalPrice {
                        Text("₱\(Int(price))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
            }
            
            Divider()
            
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "person.fill")
                    Text("\(request.seatsRequested) seat\(request.seatsRequested > 1 ? "s" : "")")
                }
                .font(.caption)
                .foregroundColor(.secondary)
                
                Spacer()
                
                Text(formatDate(request.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}
