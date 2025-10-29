import SwiftUI

struct ReviewRideSheet: View {
    let ride: Ride
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var supabaseService: SupabaseService
    
    @State private var rating: Int = 5
    @State private var punctualityRating: Int = 5
    @State private var communicationRating: Int = 5
    @State private var cleanlinessRating: Int = 5
    @State private var comment: String = ""
    @State private var isSubmitting = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var hasAlreadyReviewed = false
    @State private var isCheckingReview = true
    
    var body: some View {
        NavigationStack {
            if isCheckingReview {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Checking review status...")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if hasAlreadyReviewed {
                VStack(spacing: 20) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.green)
                    
                    Text("Already Reviewed")
                        .font(.system(size: 24, weight: .bold))
                    
                    Text("You have already submitted a review for this ride.")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    Button("Close") {
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
                    .background(Color(red: 128/255, green: 0, blue: 0))
                    .cornerRadius(12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "star.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        
                        Text("Rate Your Ride")
                            .font(.system(size: 24, weight: .bold))
                        
                        Text("Help others by sharing your experience")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Driver Info
                    VStack(spacing: 12) {
                        Text("Driver")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 128/255, green: 0, blue: 0).opacity(0.1))
                                    .frame(width: 50, height: 50)
                                Image(systemName: "person.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(ride.driverName ?? "Driver")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("\(ride.fromLocation) → \(ride.toLocation)")
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }
                    
                    // Overall Rating
                    VStack(spacing: 16) {
                        Text("Overall Rating")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        HStack(spacing: 16) {
                            ForEach(1...5, id: \.self) { star in
                                Button(action: { rating = star }) {
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.system(size: 36))
                                        .foregroundColor(star <= rating ? Color(red: 255/255, green: 204/255, blue: 0) : .gray.opacity(0.3))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    
                    // Detailed Ratings
                    VStack(spacing: 16) {
                        Text("Detailed Ratings")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        VStack(spacing: 16) {
                            RatingRow(title: "Punctuality", icon: "clock.fill", rating: $punctualityRating)
                            RatingRow(title: "Communication", icon: "message.fill", rating: $communicationRating)
                            RatingRow(title: "Cleanliness", icon: "sparkles", rating: $cleanlinessRating)
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    
                    // Comment
                    VStack(spacing: 12) {
                        Text("Comment (Optional)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        TextEditor(text: $comment)
                            .frame(height: 120)
                            .padding(12)
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                        
                        if comment.isEmpty {
                            Text("Share your experience with other riders...")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, 16)
                                .padding(.top, -108)
                                .allowsHitTesting(false)
                        }
                    }
                    
                    // Submit Button
                    Button(action: submitReview) {
                        if isSubmitting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                        } else {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Submit Review")
                            }
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                        }
                    }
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
                    .disabled(isSubmitting)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            }
        }
        .navigationTitle("Review Ride")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
        .alert(isPresented: $showingAlert) {
            Alert(
                title: Text("Review Submitted"),
                message: Text(alertMessage),
                dismissButton: .default(Text("OK")) {
                    dismiss()
                }
            )
        }
        .onAppear {
            checkIfAlreadyReviewed()
        }
    }
    
    func checkIfAlreadyReviewed() {
        guard let currentUserId = supabaseService.currentUser?.id else {
            isCheckingReview = false
            return
        }
        
        Task {
            do {
                let reviewExists = try await supabaseService.checkIfReviewExists(
                    rideId: ride.id,
                    reviewerId: currentUserId
                )
                
                await MainActor.run {
                    hasAlreadyReviewed = reviewExists
                    isCheckingReview = false
                }
            } catch {
                await MainActor.run {
                    isCheckingReview = false
                }
            }
        }
    }
    
    func submitReview() {
        guard let driverId = ride.driverId as UUID? else {
            alertMessage = "Error: Driver information not available"
            showingAlert = true
            return
        }
        
        isSubmitting = true
        let service = supabaseService
        
        Task {
            do {
                // Submit the review
                try await service.submitReview(
                    rideId: ride.id,
                    revieweeId: driverId,
                    rating: rating,
                    comment: comment.isEmpty ? nil : comment,
                    punctualityRating: punctualityRating,
                    communicationRating: communicationRating,
                    cleanlinessRating: cleanlinessRating
                )
                
                await MainActor.run {
                    isSubmitting = false
                    alertMessage = "Thank you for your feedback! Your review helps improve the community."
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    alertMessage = "Failed to submit review: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
}

struct RatingRow: View {
    let title: String
    let icon: String
    @Binding var rating: Int
    
    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
            }
            .frame(width: 140, alignment: .leading)
            
            Spacer()
            
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { star in
                    Button(action: { rating = star }) {
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: 18))
                            .foregroundColor(star <= rating ? Color(red: 255/255, green: 204/255, blue: 0) : .gray.opacity(0.3))
                    }
                }
            }
        }
    }
}

#Preview {
    let sampleRide = Ride(
        id: UUID(),
        driverId: UUID(),
        fromLocation: "SM City Lucena",
        toLocation: "MSEUF College",
        fromLatitude: 13.9356,
        fromLongitude: 121.6169,
        toLatitude: 13.9412,
        toLongitude: 121.6234,
        departureTime: Date(),
        estimatedArrivalTime: Date().addingTimeInterval(1800),
        availableSeats: 3,
        totalSeats: 4,
        pricePerSeat: 20.0,
        vehicleModel: "Toyota Vios",
        vehicleColor: "White",
        vehiclePlate: "ABC 1234",
        smokingAllowed: false,
        petsAllowed: false,
        luggageSpace: "Medium",
        status: .completed,
        notes: "Test ride",
        recurring: false,
        recurringDays: nil,
        driverName: "Juan Dela Cruz",
        driverRating: 4.8,
        driverImageUrl: nil,
        createdAt: Date(),
        updatedAt: Date()
    )
    
    return ReviewRideSheet(ride: sampleRide)
        .environmentObject(SupabaseService.shared)
}
