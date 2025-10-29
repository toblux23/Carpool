import SwiftUI

struct RequestRideSheet: View {
    let ride: Ride
    @EnvironmentObject var supabaseService: SupabaseService
    @Environment(\.dismiss) var dismiss
    
    @State private var seatsRequested: Int = 1
    @State private var pickupLocation: String = ""
    @State private var message: String = ""
    @State private var isSubmitting = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    private var totalPrice: Double {
        ride.pricePerSeat * Double(seatsRequested)
    }
    
    private var isValid: Bool {
        seatsRequested > 0 && seatsRequested <= ride.availableSeats
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Ride Summary
                    rideSummarySection
                    
                    // Seats Selection
                    seatsSelectionSection
                    
                    // Pickup Location (Optional)
                    pickupLocationSection
                    
                    // Message to Driver (Optional)
                    messageSection
                    
                    // Price Summary
                    priceSummarySection
                    
                    // Submit Button
                    submitButton
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Request Ride")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                }
            }
            .alert(isPresented: $showingAlert) {
                Alert(
                    title: Text(alertMessage.contains("Success") ? "Success" : "Error"),
                    message: Text(alertMessage),
                    dismissButton: .default(Text("OK")) {
                        if alertMessage.contains("Success") {
                            dismiss()
                        }
                    }
                )
            }
        }
    }
    
    // MARK: - Ride Summary Section
    private var rideSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("RIDE DETAILS")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    VStack(spacing: 6) {
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0))
                            .frame(width: 10, height: 10)
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 2, height: 30)
                        Circle()
                            .fill(Color(red: 128/255, green: 0, blue: 0))
                            .frame(width: 10, height: 10)
                    }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("From")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(ride.fromLocation)
                                .font(.system(size: 16, weight: .semibold))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("To")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(ride.toLocation)
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    Spacer()
                }
                
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(formatDateTime(ride.departureTime))
                            .font(.system(size: 13))
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                        Text("\(ride.availableSeats) seats")
                            .font(.system(size: 13))
                    }
                }
                .foregroundColor(.secondary)
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Seats Selection Section
    private var seatsSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NUMBER OF SEATS")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                HStack {
                    Text("How many seats do you need?")
                        .font(.system(size: 15))
                        .foregroundColor(.primary)
                    Spacer()
                }
                
                HStack(spacing: 20) {
                    Button(action: {
                        if seatsRequested > 1 {
                            seatsRequested -= 1
                        }
                    }) {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(seatsRequested > 1 ? Color(red: 128/255, green: 0, blue: 0) : .gray)
                    }
                    .disabled(seatsRequested <= 1)
                    
                    Text("\(seatsRequested)")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        .frame(minWidth: 60)
                    
                    Button(action: {
                        if seatsRequested < ride.availableSeats {
                            seatsRequested += 1
                        }
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(seatsRequested < ride.availableSeats ? Color(red: 128/255, green: 0, blue: 0) : .gray)
                    }
                    .disabled(seatsRequested >= ride.availableSeats)
                }
                .frame(maxWidth: .infinity)
                
                Text("Available: \(ride.availableSeats) seat\(ride.availableSeats == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Pickup Location Section
    private var pickupLocationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PICKUP LOCATION (OPTIONAL)")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    Text("Specify your pickup location")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                TextField("e.g., SM Mall entrance, Starbucks corner", text: $pickupLocation)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Message Section
    private var messageSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MESSAGE TO DRIVER (OPTIONAL)")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "message.fill")
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    Text("Add a note for the driver")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                TextEditor(text: $message)
                    .frame(height: 80)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Price Summary Section
    private var priceSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PRICE SUMMARY")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                HStack {
                    Text("Price per seat")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("₱\(Int(ride.pricePerSeat))")
                        .font(.system(size: 14, weight: .medium))
                }
                
                HStack {
                    Text("Number of seats")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(seatsRequested)")
                        .font(.system(size: 14, weight: .medium))
                }
                
                Divider()
                
                HStack {
                    Text("Total")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    Spacer()
                    Text("₱\(Int(totalPrice))")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Submit Button
    private var submitButton: some View {
        Button(action: submitRequest) {
            HStack(spacing: 8) {
                if isSubmitting {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Send Request")
                }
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
        .disabled(!isValid || isSubmitting)
        .opacity(!isValid || isSubmitting ? 0.6 : 1.0)
    }
    
    // MARK: - Helper Functions
    func submitRequest() {
        guard isValid else { return }
        
        isSubmitting = true
        let service = supabaseService
        let messageText = message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : message
        let pickupText = pickupLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : pickupLocation
        
        Task {
            do {
                let request = try await service.requestRide(
                    rideId: ride.id,
                    seatsRequested: seatsRequested,
                    message: messageText
                )
                
                await MainActor.run {
                    isSubmitting = false
                    alertMessage = "Success! Your ride request has been sent.\nTotal: ₱\(Int(totalPrice))"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    alertMessage = "Failed to send request: \(error.localizedDescription)"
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
