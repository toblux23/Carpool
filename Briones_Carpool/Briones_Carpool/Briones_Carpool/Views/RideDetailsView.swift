import SwiftUI
import MapKit

struct RideDetailsView: View {
    let ride: Ride
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var supabaseService: SupabaseService
    
    @State private var passengers: [RideRequest] = []
    @State private var isLoadingPassengers = true
    @State private var myRequest: RideRequest?
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showingRequestSheet = false
    @State private var showingRouteMap = false
    @State private var showingReviewSheet = false
    
    private var isDriver: Bool {
        ride.driverId == supabaseService.currentUser?.id
    }
    
    private var takenSeats: Int {
        passengers.reduce(0) { $0 + $1.seatsRequested }
    }
    
    private var hasCoordinates: Bool {
        ride.fromLatitude != nil && ride.fromLongitude != nil &&
        ride.toLatitude != nil && ride.toLongitude != nil
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header with back button
                headerSection
                
                // Route Information
                routeSection
                
                Divider()
                    .padding(.vertical, 16)
                
                // Driver Section
                driverSection
                
                // Passengers Section (only for drivers)
                if isDriver {
                    Divider()
                        .padding(.vertical, 16)
                    
                    passengersSection
                    
                    Divider()
                        .padding(.vertical, 16)
                } else {
                    Divider()
                        .padding(.vertical, 16)
                }
                
                // Ride Details Section
                rideDetailsSection
                
                // Action Buttons
                if isDriver {
                    driverActionButtons
                        .padding(.top, 24)
                } else {
                    actionButtonSection
                        .padding(.top, 24)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarBackButtonHidden(true)
        .onAppear {
            // Only load passengers if user is the driver
            if isDriver {
                loadPassengers()
            } else {
                isLoadingPassengers = false
            }
            loadMyRequest()
        }
        .alert(isPresented: $showingAlert) {
            Alert(title: Text("Ride Request"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
        .sheet(isPresented: $showingRequestSheet) {
            RequestRideSheet(ride: ride)
                .environmentObject(supabaseService)
                .onDisappear {
                    loadMyRequest()
                }
        }
        .sheet(isPresented: $showingReviewSheet) {
            ReviewRideSheet(ride: ride)
                .environmentObject(supabaseService)
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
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
            Text("Ride Details")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)
            Spacer()
            // Invisible button for balance
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                Text("Back")
                    .font(.system(size: 16, weight: .medium))
            }
            .opacity(0)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .padding(.vertical, 16)
    }
    
    // MARK: - Route Section
    private var routeSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                VStack(spacing: 8) {
                    Circle()
                        .fill(Color(red: 128/255, green: 0, blue: 0))
                        .frame(width: 12, height: 12)
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 2, height: 40)
                    Circle()
                        .fill(Color(red: 128/255, green: 0, blue: 0))
                        .frame(width: 12, height: 12)
                }
                
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("From")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(ride.fromLocation)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("To")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(ride.toLocation)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                }
                Spacer()
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
            
            // View Route Button
            if hasCoordinates {
                Button(action: { showingRouteMap = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 16))
                        Text("View Route on Map")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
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
                    .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .sheet(isPresented: $showingRouteMap) {
                    if let fromLat = ride.fromLatitude,
                       let fromLon = ride.fromLongitude,
                       let toLat = ride.toLatitude,
                       let toLon = ride.toLongitude {
                        RouteMapView(
                            fromCoordinate: CLLocationCoordinate2D(latitude: fromLat, longitude: fromLon),
                            toCoordinate: CLLocationCoordinate2D(latitude: toLat, longitude: toLon),
                            fromName: ride.fromLocation,
                            toName: ride.toLocation
                        )
                    }
                }
            }
            
            // Time and Price
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "clock.fill")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Departure")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(formatDateTime(ride.departureTime))
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.white)
                .cornerRadius(10)
                
                HStack(spacing: 8) {
                    Image(systemName: "dollarsign.circle.fill")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Price")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("₱\(Int(ride.pricePerSeat))")
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.white)
                .cornerRadius(10)
            }
        }
    }
    
    // MARK: - Driver Section
    private var driverSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DRIVER")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 12) {
                // Driver Image
                if let imageUrl = ride.driverImageUrl, let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 60)
                            .clipShape(Circle())
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 60, height: 60)
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                } else {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 60, height: 60)
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.driverName ?? "Driver")
                        .font(.system(size: 18, weight: .bold))
                    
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
                Spacer()
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
            
            // Vehicle Info
            if let vehicle = ride.vehicleModel {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "car.fill")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(vehicle)
                            .font(.system(size: 14, weight: .medium))
                        if let color = ride.vehicleColor {
                            Text("• \(color)")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if let plate = ride.vehiclePlate {
                        HStack(spacing: 8) {
                            Image(systemName: "number.square.fill")
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            Text(plate)
                                .font(.system(size: 14, weight: .medium))
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .cornerRadius(10)
            }
            
            // Preferences
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Image(systemName: ride.smokingAllowed ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(ride.smokingAllowed ? .green : .red)
                    Text("Smoking")
                        .font(.caption)
                }
                
                HStack(spacing: 6) {
                    Image(systemName: ride.petsAllowed ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(ride.petsAllowed ? .green : .red)
                    Text("Pets")
                        .font(.caption)
                }
                
                Spacer()
            }
            .padding(12)
            .background(Color.white)
            .cornerRadius(10)
        }
    }
    
    // MARK: - Passengers Section
    private var passengersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PASSENGERS")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(takenSeats)/\(ride.totalSeats) seats taken")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if isLoadingPassengers {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding()
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .cornerRadius(12)
            } else if passengers.isEmpty {
                Text("No passengers yet")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
            } else {
                VStack(spacing: 8) {
                    ForEach(passengers) { passenger in
                        PassengerRow(passenger: passenger, isDriver: isDriver)
                    }
                }
                .padding(12)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
            }
        }
    }
    
    // MARK: - Ride Details Section
    private var rideDetailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("RIDE INFORMATION")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                InfoRow(icon: "person.3.fill", title: "Available Seats", value: "\(ride.availableSeats)")
                InfoRow(icon: "briefcase.fill", title: "Luggage Space", value: ride.luggageSpace ?? "Not specified")
                
                if let notes = ride.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "note.text")
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            Text("Notes")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        Text(notes)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        }
    }
    
    // MARK: - Driver Action Buttons
    private var driverActionButtons: some View {
        VStack(spacing: 12) {
            // Status indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)
                Text("Status: \(ride.status.displayText)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 8)
            
            // Action buttons based on status
            if ride.status == .scheduled {
                // Notify at Pickup button
                Button(action: notifyAtPickup) {
                    HStack(spacing: 8) {
                        Image(systemName: "bell.fill")
                        Text("Notify at Pickup")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.orange,
                                Color.orange.opacity(0.8)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                
                // Start Ride button
                Button(action: startRide) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.circle.fill")
                        Text("Start Ride")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.green,
                                Color.green.opacity(0.8)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.green.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                
                // Cancel Ride button
                Button(action: showCancelRideAlert) {
                    HStack(spacing: 8) {
                        Image(systemName: "xmark.circle.fill")
                        Text("Cancel Ride")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.red)
                    .cornerRadius(12)
                    .shadow(color: Color.red.opacity(0.3), radius: 8, x: 0, y: 4)
                }
            } else if ride.status == .inProgress {
                // Complete Ride button
                Button(action: completeRide) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Complete Ride")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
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
                    .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 8, x: 0, y: 4)
                }
            } else if ride.status == .completed {
                // Completed status
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Ride Completed")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.gray)
                .cornerRadius(12)
            } else if ride.status == .cancelled {
                // Cancelled status
                HStack(spacing: 8) {
                    Image(systemName: "xmark.circle.fill")
                    Text("Ride Cancelled")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.red.opacity(0.7))
                .cornerRadius(12)
            }
        }
    }
    
    private var statusColor: Color {
        switch ride.status {
        case .scheduled: return .blue
        case .inProgress: return .orange
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    // MARK: - Action Button Section
    private var actionButtonSection: some View {
        VStack(spacing: 12) {
            if let request = myRequest {
                // Show status based on request
                if request.status == .accepted {
                    // Check if ride is completed - show review button
                    if ride.status == .completed {
                        Button(action: { showingReviewSheet = true }) {
                            HStack(spacing: 8) {
                                Image(systemName: "star.fill")
                                Text("Rate Your Experience")
                            }
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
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
                            .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Request Accepted")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.green)
                        .cornerRadius(12)
                    }
                } else if request.status == .rejected {
                    HStack(spacing: 8) {
                        Image(systemName: "xmark.circle.fill")
                        Text("Request Rejected")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.red.opacity(0.7))
                    .cornerRadius(12)
                } else {
                    // Pending - show cancel button
                    Button(action: cancelRequest) {
                        HStack(spacing: 8) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Cancel Request")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.orange)
                        .cornerRadius(12)
                        .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                }
            } else {
                // No request - show request button
                Button(action: { showingRequestSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Request Ride")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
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
                    .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .disabled(ride.availableSeats <= 0)
                .opacity(ride.availableSeats <= 0 ? 0.5 : 1.0)
            }
        }
    }
    
    // MARK: - Helper Functions
    func loadPassengers() {
        let service = supabaseService
        Task {
            do {
                let fetchedPassengers = try await service.fetchRidePassengers(rideId: ride.id)
                await MainActor.run {
                    passengers = fetchedPassengers
                    isLoadingPassengers = false
                }
            } catch {
                await MainActor.run {
                    isLoadingPassengers = false
                    print("⚠️ Failed to load passengers: \(error)")
                }
            }
        }
    }
    
    func loadMyRequest() {
        let service = supabaseService
        Task {
            do {
                let request = try await service.checkIfRideRequested(rideId: ride.id)
                await MainActor.run {
                    myRequest = request
                }
            } catch {
                print("⚠️ Failed to check request status: \(error)")
            }
        }
    }
    
    func cancelRequest() {
        guard let request = myRequest else { return }
        
        let service = supabaseService
        Task {
            do {
                try await service.cancelRideRequest(requestId: request.id)
                await MainActor.run {
                    myRequest = nil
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
    
    // MARK: - Driver Actions
    
    func notifyAtPickup() {
        let service = supabaseService
        Task {
            do {
                try await service.notifyPassengersAtPickup(rideId: ride.id)
                await MainActor.run {
                    alertMessage = "All passengers have been notified that you're at the pickup location! 🔔"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to notify passengers: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func startRide() {
        let service = supabaseService
        Task {
            do {
                try await service.startRide(rideId: ride.id)
                await MainActor.run {
                    alertMessage = "Ride started! All passengers have been notified. 🚗"
                    showingAlert = true
                    // Refresh the view by dismissing and coming back
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to start ride: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func completeRide() {
        let service = supabaseService
        Task {
            do {
                try await service.completeRide(rideId: ride.id)
                await MainActor.run {
                    alertMessage = "Ride completed! All passengers have been notified. ✅"
                    showingAlert = true
                    // Refresh the view by dismissing and coming back
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to complete ride: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func showCancelRideAlert() {
        // For now, just cancel without reason
        // You can add a text field alert later for reason
        cancelRideAction(reason: nil)
    }
    
    func cancelRideAction(reason: String?) {
        let service = supabaseService
        Task {
            do {
                try await service.cancelRide(rideId: ride.id, reason: reason)
                await MainActor.run {
                    alertMessage = "Ride cancelled. All passengers have been notified. 🚫"
                    showingAlert = true
                    // Refresh the view by dismissing and coming back
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to cancel ride: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Supporting Views

struct PassengerRow: View {
    let passenger: RideRequest
    let isDriver: Bool
    
    var displayName: String {
        guard let fullName = passenger.requesterName else { return "Passenger" }
        
        if isDriver {
            return fullName
        } else {
            // Show first name only for privacy
            return fullName.components(separatedBy: " ").first ?? "Passenger"
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 32))
                .foregroundColor(Color(red: 128/255, green: 0, blue: 0).opacity(0.7))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(size: 15, weight: .semibold))
                Text("\(passenger.seatsRequested) seat\(passenger.seatsRequested > 1 ? "s" : "")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
        }
        .padding(.vertical, 8)
    }
}
