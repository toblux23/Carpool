import SwiftUI



struct FindRideView: View {
    @State private var rideRequests: [UUID: RideRequest] = [:] // Map ride ID to request
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var searchText = ""
    @State private var rides: [Ride] = []
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 128/255, green: 0, blue: 0).opacity(0.05),
                        Color.white
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Button(action: { dismiss() }) {
                            HStack(spacing: 6) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Back")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .cornerRadius(20)
                            .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal)
                    
                    // Title
                    HStack(spacing: 12) {
                        Image(systemName: "magnifyingglass.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text("Find Ride")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.bottom, 16)

                    // Search Bar
                    HStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Where are you off to?", text: $searchText)
                            .font(.system(size: 16))
                    }
                    .padding(14)
                    .background(Color.white)
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    .padding(.horizontal)

                if isLoading {
                    ProgressView().padding()
                } else if rides.isEmpty {
                    Text("No rides found.")
                        .padding()
                        .foregroundColor(.gray)
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            HStack(spacing: 8) {
                                Image(systemName: "location.circle.fill")
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                Text("Nearby Rides")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("\(rides.filter { searchText.isEmpty ? true : $0.toLocation.localizedCaseInsensitiveContains(searchText) }.count)")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color(red: 128/255, green: 0, blue: 0))
                                    .cornerRadius(12)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            ForEach(rides.filter { searchText.isEmpty ? true : $0.toLocation.localizedCaseInsensitiveContains(searchText) }) { ride in
                                let request = rideRequests[ride.id]
                                let isCreator = ride.driverId == supabaseService.currentUser?.id

                                NavigationLink(destination: RideDetailsView(ride: ride)) {
                                    // Creator sees Delete button
                                    if isCreator {
                                        RideCardView(
                                            ride: ride,
                                            request: nil,
                                            onRequest: {},
                                            onCancel: { deleteRide(rideId: ride.id) },
                                            deleteMode: true
                                        )
                                        .padding(.horizontal, 8)
                                    } else {
                                        // Normal user sees Request or Cancel based on request status
                                        RideCardView(
                                            ride: ride,
                                            request: request,
                                            onRequest: { createRideRequest(for: ride) },
                                            onCancel: { 
                                                if let request = request {
                                                    cancelRideRequest(request: request)
                                                }
                                            },
                                            deleteMode: false
                                        )
                                        .padding(.horizontal, 8)
                                    }
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
            }
            }
            .navigationBarBackButtonHidden(true)
            .onAppear(perform: loadRides)
            .alert(isPresented: $showingAlert) {
                Alert(title: Text("Ride Request"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
            }
        }
    }

    func loadRides() {
        Task {
            do {
                isLoading = true
                rides = try await supabaseService.fetchAvailableRides()
                
                // Load user's ride requests
                await loadUserRequests()
                
                isLoading = false
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to load rides: \(error.localizedDescription)"
                    showingAlert = true
                    isLoading = false
                }
            }
        }
    }
    
    func loadUserRequests() async {
        do {
            let requests = try await supabaseService.fetchMyRideRequests()
            await MainActor.run {
                // Map requests by ride ID for quick lookup
                rideRequests = Dictionary(uniqueKeysWithValues: requests.map { ($0.rideId, $0) })
                print("✅ Loaded \(requests.count) user requests")
            }
        } catch {
            print("⚠️ Failed to load user requests: \(error)")
        }
    }

    func createRideRequest(for ride: Ride) {
        guard supabaseService.currentUser != nil else {
            alertMessage = "You must be signed in to request a ride."
            showingAlert = true
            return
        }
        
        // Check if no seats available
        if ride.availableSeats <= 0 {
            alertMessage = "Sorry, no seats available for this ride."
            showingAlert = true
            return
        }
        
        Task {
            do {
                let request = try await supabaseService.requestRide(rideId: ride.id, seatsRequested: 1, message: nil)
                await MainActor.run {
                    // Add to local tracking
                    rideRequests[ride.id] = request
                    alertMessage = "Successfully requested this ride! Total: ₱\(Int(request.totalPrice ?? 0))"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to send ride request: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }


    func cancelRideRequest(request: RideRequest) {
        Task {
            do {
                try await supabaseService.cancelRideRequest(requestId: request.id)
                await MainActor.run {
                    // Remove from local tracking
                    rideRequests.removeValue(forKey: request.rideId)
                    alertMessage = "Ride request cancelled successfully."
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to cancel request: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }

    func deleteRide(rideId: UUID) {
        print("Notification system will be implemented with Supabase")
    }
    
    func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// Firebase extension removed - now using Supabase models

struct RideCardView: View {
    let ride: Ride
    let request: RideRequest? // nil if not requested, contains request if requested
    let onRequest: () -> Void
    let onCancel: () -> Void
    let deleteMode: Bool  // when true show Delete button instead of Request/Cancel
    
    // Helper function to format time
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Driver Info
            HStack(alignment: .center, spacing: 12) {
                // Driver Image
                ZStack {
                    Circle()
                        .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                        .frame(width: 60, height: 60)
                    
                    if let imageUrl = ride.driverImageUrl, let url = URL(string: imageUrl) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 56, height: 56)
                                .clipShape(Circle())
                        } placeholder: {
                            Image(systemName: "person.circle.fill")
                                .resizable()
                                .frame(width: 40, height: 40)
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        }
                    } else {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 40, height: 40)
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.driverName ?? "Loading...")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    
                    if let rating = ride.driverRating {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.yellow)
                            Text(String(format: "%.1f", rating))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Action Button
                if deleteMode {
                    Button(action: onCancel) {
                        HStack(spacing: 6) {
                            Image(systemName: "trash.fill")
                            Text("Delete")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                } else if let request = request {
                    // Show status and cancel button based on request status
                    VStack(spacing: 4) {
                        if request.status == .accepted {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Accepted")
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.green)
                            .cornerRadius(12)
                        } else if request.status == .rejected {
                            HStack(spacing: 6) {
                                Image(systemName: "xmark.circle.fill")
                                Text("Rejected")
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.red.opacity(0.7))
                            .cornerRadius(12)
                        } else {
                            // Pending - show cancel button
                            Button(action: onCancel) {
                                HStack(spacing: 6) {
                                    Image(systemName: "xmark.circle.fill")
                                    Text("Cancel")
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color.orange)
                                .cornerRadius(12)
                            }
                        }
                    }
                } else {
                    // No request - show request button
                    Button(action: onRequest) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Request")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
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
                        .cornerRadius(12)
                        .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 4, x: 0, y: 2)
                    }
                    .disabled(ride.availableSeats <= 0)
                    .opacity(ride.availableSeats <= 0 ? 0.5 : 1.0)
                }
            }
            
            Divider()
            
            // Route Info
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                            .frame(width: 32, height: 32)
                        Image(systemName: "circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    Text(ride.fromLocation)
                        .font(.system(size: 16, weight: .medium))
                    Spacer()
                }
                
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                            .frame(width: 32, height: 32)
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    Text(ride.toLocation)
                        .font(.system(size: 16, weight: .medium))
                    Spacer()
                }
            }
            
            Divider()
            
            // Details Grid
            HStack(spacing: 12) {
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "philippinepeso.circle.fill")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text("\(Int(ride.pricePerSeat))")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    Text("Price")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 128/255, green: 0, blue: 0).opacity(0.05))
                .cornerRadius(12)
                
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "person.2.fill")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text("\(ride.availableSeats)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    Text("Seats")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 128/255, green: 0, blue: 0).opacity(0.05))
                .cornerRadius(12)
                
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(formatTime(ride.departureTime))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    Text("Time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 128/255, green: 0, blue: 0).opacity(0.05))
                .cornerRadius(12)
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 16)
    }
}
