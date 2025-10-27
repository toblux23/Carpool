import SwiftUI
import MapKit

struct CreateRideView: View {
    @State private var departureFrom = ""
    @State private var departureTo = ""
    @State private var date = Date()
    @State private var time = Date()
    @State private var seats = 4
    @State private var price = 20
    @State private var paymentMethod = "Cash"
    
    // Location coordinates
    @State private var fromCoordinate: CLLocationCoordinate2D?
    @State private var toCoordinate: CLLocationCoordinate2D?
    
    // Enhanced fields
    @State private var vehicleModel = ""
    @State private var vehicleColor = ""
    @State private var vehiclePlate = ""
    @State private var smokingAllowed = false
    @State private var petsAllowed = false
    @State private var notes = ""
    @State private var estimatedDuration: TimeInterval = 1800 // 30 min default
    
    // UI State
    @State private var isLoading = false
    @State private var showingSuccess = false
    @State private var errorMessage: String?
    @State private var showingMapSelector = false
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var supabaseService: SupabaseService

    let paymentMethods = [
        ("Cash", "banknote.fill"),
        ("Card", "creditcard.fill")
    ]
    
    let durationOptions: [(String, TimeInterval)] = [
        ("15 min", 900),
        ("30 min", 1800),
        ("45 min", 2700),
        ("1 hour", 3600),
        ("1.5 hours", 5400),
        ("2 hours", 7200)
    ]
    
    func createRide(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let user = supabaseService.currentUser else {
            completion(.failure(NSError(domain: "CreateRide", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not logged in."])))
            return
        }

        let calendar = Calendar.current
        let combinedDate = calendar.date(
            bySettingHour: calendar.component(.hour, from: time),
            minute: calendar.component(.minute, from: time),
            second: 0,
            of: date
        ) ?? Date()
        
        let estimatedArrival = combinedDate.addingTimeInterval(estimatedDuration)

        let request = CreateRideRequest(
            driverId: user.id,
            fromLocation: departureFrom,
            toLocation: departureTo,
            fromLatitude: fromCoordinate?.latitude,
            fromLongitude: fromCoordinate?.longitude,
            toLatitude: toCoordinate?.latitude,
            toLongitude: toCoordinate?.longitude,
            departureTime: combinedDate,
            estimatedArrivalTime: estimatedArrival,
            availableSeats: seats,
            totalSeats: seats,
            pricePerSeat: Double(price),
            vehicleModel: vehicleModel.isEmpty ? nil : vehicleModel,
            vehicleColor: vehicleColor.isEmpty ? nil : vehicleColor,
            vehiclePlate: vehiclePlate.isEmpty ? nil : vehiclePlate,
            smokingAllowed: smokingAllowed,
            petsAllowed: petsAllowed,
            luggageSpace: "Medium",
            status: "scheduled",
            notes: notes.isEmpty ? nil : notes,
            recurring: false,
            recurringDays: nil
        )

        Task {
            do {
                _ = try await supabaseService.createRide(request)
                await MainActor.run {
                    completion(.success(()))
                }
            } catch {
                await MainActor.run {
                    completion(.failure(error))
                }
            }
        }
    }

    var body: some View {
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
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header with back button and title
                    HStack {
                        Button(action: {
                            dismiss()
                        }) {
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
                    .padding(.top, 10)

                    // Title with icon
                    HStack(spacing: 12) {
                        Image(systemName: "car.fill")
                            .font(.system(size: 28))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text("Create Ride")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.bottom, 8)

                    // Route Card - Interactive Map Selector
                    Button(action: { showingMapSelector = true }) {
                        VStack(spacing: 16) {
                            HStack(spacing: 8) {
                                Image(systemName: "map.fill")
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                Text("Route")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                Spacer()
                                Image(systemName: departureFrom.isEmpty ? "chevron.right" : "checkmark.circle.fill")
                                    .foregroundColor(departureFrom.isEmpty ? .secondary : .green)
                            }
                            
                            if departureFrom.isEmpty && departureTo.isEmpty {
                                // Empty state - prompt to select
                                VStack(spacing: 12) {
                                    Image(systemName: "map")
                                        .font(.system(size: 40))
                                        .foregroundColor(.secondary)
                                    Text("Tap to select route on map")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 30)
                            } else {
                                // Show selected locations
                                VStack(spacing: 12) {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.green.opacity(0.2))
                                                .frame(width: 40, height: 40)
                                            Image(systemName: "circle.fill")
                                                .foregroundColor(.green)
                                                .font(.system(size: 12))
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("From")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Text(departureFrom.isEmpty ? "Not selected" : departureFrom)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                    
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.red.opacity(0.2))
                                                .frame(width: 40, height: 40)
                                            Image(systemName: "mappin.circle.fill")
                                                .foregroundColor(.red)
                                                .font(.system(size: 20))
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("To")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Text(departureTo.isEmpty ? "Not selected" : departureTo)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .sheet(isPresented: $showingMapSelector) {
                        InteractiveMapView(
                            fromLocation: $departureFrom,
                            toLocation: $departureTo,
                            fromCoordinate: $fromCoordinate,
                            toCoordinate: $toCoordinate
                        )
                    }

                    // Departure & Details Card
                    VStack(spacing: 20) {
                        HStack(spacing: 8) {
                            Image(systemName: "calendar.badge.clock")
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            Text("Schedule & Details")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        
                        // Date and Time
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                                        .frame(width: 50, height: 50)
                                    Image(systemName: "calendar")
                                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                        .font(.system(size: 20))
                                }
                                DatePicker("", selection: $date, displayedComponents: .date)
                                    .labelsHidden()
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(12)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                                        .frame(width: 50, height: 50)
                                    Image(systemName: "clock.fill")
                                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                        .font(.system(size: 20))
                                }
                                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(12)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        }
                        
                        Divider()
                        
                        // Seats
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Seats Available")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("How many passengers?")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 16) {
                                Button(action: { if seats > 1 { seats -= 1 } }) {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                        .font(.system(size: 32))
                                }
                                Text("\(seats)")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                    .frame(minWidth: 40)
                                Button(action: { if seats < 12 { seats += 1 } }) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                        .font(.system(size: 32))
                                }
                            }
                        }
                        
                        Divider()
                        
                        // Price
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Price per Seat")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Set your fare")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 8) {
                                TextField("", value: $price, formatter: NumberFormatter())
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.center)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                    .frame(width: 80)
                                    .padding(.vertical, 8)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                
                                Text("PHP")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)

                    // Payment Method Card
                    VStack(spacing: 16) {
                        HStack(spacing: 8) {
                            Image(systemName: "creditcard.fill")
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            Text("Payment Method")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        
                        HStack(spacing: 12) {
                            ForEach(paymentMethods, id: \.0) { method, systemName in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        paymentMethod = method
                                    }
                                }) {
                                    VStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(paymentMethod == method ? 
                                                      Color(red: 128/255, green: 0, blue: 0) : 
                                                      Color(.systemGray5))
                                                .frame(width: 50, height: 50)
                                            Image(systemName: systemName)
                                                .foregroundColor(paymentMethod == method ? .white : .gray)
                                                .font(.system(size: 22))
                                        }
                                        Text(method)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(paymentMethod == method ? 
                                                           Color(red: 128/255, green: 0, blue: 0) : 
                                                           .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(paymentMethod == method ? 
                                              Color(red: 128/255, green: 0, blue: 0).opacity(0.1) : 
                                              Color(.systemGray6))
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(paymentMethod == method ? 
                                                  Color(red: 128/255, green: 0, blue: 0) : 
                                                  Color.clear, lineWidth: 2)
                                    )
                                }
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    
                    // Vehicle & Preferences Card
                    VStack(spacing: 20) {
                        HStack(spacing: 8) {
                            Image(systemName: "car.circle.fill")
                                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            Text("Vehicle & Preferences")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        
                        // Duration
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Estimated Duration")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Travel time")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Picker("", selection: $estimatedDuration) {
                                ForEach(durationOptions, id: \.1) { label, duration in
                                    Text(label).tag(duration)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(Color(red: 128/255, green: 0, blue: 0))
                        }
                        
                        Divider()
                        
                        // Vehicle Details
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Vehicle Details (Optional)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.secondary)
                            
                            TextField("Vehicle Model (e.g., Toyota Vios)", text: $vehicleModel)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                            
                            HStack(spacing: 12) {
                                TextField("Color", text: $vehicleColor)
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                
                                TextField("Plate", text: $vehiclePlate)
                                    .textInputAutocapitalization(.characters)
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                            }
                        }
                        
                        Divider()
                        
                        // Preferences
                        VStack(spacing: 12) {
                            HStack {
                                ZStack {
                                    Circle()
                                        .fill(smokingAllowed ? 
                                              Color(red: 128/255, green: 0, blue: 0).opacity(0.1) : 
                                              Color(.systemGray6))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "smoke.fill")
                                        .foregroundColor(smokingAllowed ? 
                                                       Color(red: 128/255, green: 0, blue: 0) : 
                                                       .gray)
                                }
                                Text("Smoking Allowed")
                                    .font(.system(size: 16))
                                Spacer()
                                Toggle("", isOn: $smokingAllowed)
                                    .labelsHidden()
                                    .tint(Color(red: 128/255, green: 0, blue: 0))
                            }
                            
                            HStack {
                                ZStack {
                                    Circle()
                                        .fill(petsAllowed ? 
                                              Color(red: 128/255, green: 0, blue: 0).opacity(0.1) : 
                                              Color(.systemGray6))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "pawprint.fill")
                                        .foregroundColor(petsAllowed ? 
                                                       Color(red: 128/255, green: 0, blue: 0) : 
                                                       .gray)
                                }
                                Text("Pets Allowed")
                                    .font(.system(size: 16))
                                Spacer()
                                Toggle("", isOn: $petsAllowed)
                                    .labelsHidden()
                                    .tint(Color(red: 128/255, green: 0, blue: 0))
                            }
                        }
                        
                        Divider()
                        
                        // Notes
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Additional Notes (Optional)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.secondary)
                            TextEditor(text: $notes)
                                .frame(height: 100)
                                .padding(8)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(.systemGray5), lineWidth: 1)
                                )
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)

                // Error message
                if let errorMessage = errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(errorMessage)
                            .font(.system(size: 14))
                            .foregroundColor(.red)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                
                // Create button
                Button(action: {
                    // Validate locations are selected
                    guard !departureFrom.isEmpty && !departureTo.isEmpty else {
                        errorMessage = "Please select pickup and destination on the map"
                        return
                    }
                    
                    isLoading = true
                    errorMessage = nil
                    
                    createRide { result in
                        isLoading = false
                        switch result {
                        case .success():
                            showingSuccess = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                dismiss()
                            }
                        case .failure(let error):
                            errorMessage = "Error: \(error.localizedDescription)"
                        }
                    }
                }) {
                    HStack(spacing: 12) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            Text("Creating...")
                                .font(.system(size: 18, weight: .bold))
                        } else if showingSuccess {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 24))
                            Text("Ride Created!")
                                .font(.system(size: 18, weight: .bold))
                        } else {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 24))
                            Text("Create Ride")
                                .font(.system(size: 18, weight: .bold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: showingSuccess ? 
                                             [Color.green, Color.green.opacity(0.8)] :
                                             [Color(red: 128/255, green: 0, blue: 0), 
                                              Color(red: 160/255, green: 0, blue: 0)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                    .shadow(color: (showingSuccess ? Color.green : Color(red: 128/255, green: 0, blue: 0)).opacity(0.4), 
                           radius: 12, x: 0, y: 6)
                }
                .disabled(isLoading || showingSuccess)
                .padding(.horizontal)
                .padding(.top, 24)
                .padding(.bottom, 32)
            }
            .padding(.horizontal)
            }
        }
    }
}

#Preview {
    CreateRideView()
}
