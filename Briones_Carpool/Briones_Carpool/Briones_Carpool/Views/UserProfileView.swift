import SwiftUI

struct UserProfileView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var userProfile: UserProfileData?
    @State private var isLoading = true
    @State private var showingSignOutAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    if isLoading {
                        ProgressView()
                            .padding(.top, 100)
                    } else if let profile = userProfile {
                        // Profile Header
                        profileHeaderSection(profile: profile)
                        
                        // User Info
                        userInfoSection(profile: profile)
                        
                        // Driver Status (if driver)
                        if profile.isDriver {
                            driverStatusSection(profile: profile)
                        }
                        
                        // Statistics
                        statisticsSection(profile: profile)
                        
                        // Sign Out Button
                        signOutButton
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadProfile()
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    signOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }
    
    // MARK: - Profile Header Section
    private func profileHeaderSection(profile: UserProfileData) -> some View {
        VStack(spacing: 16) {
            // Profile Image
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 128/255, green: 0, blue: 0),
                                Color(red: 160/255, green: 0, blue: 0)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                
                if let imageUrl = profile.profileImageUrl, let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 120, height: 120)
                            .clipShape(Circle())
                    } placeholder: {
                        Image(systemName: "person.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                    }
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.white)
                }
            }
            .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
            
            // Name
            Text(profile.fullName ?? "User")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.primary)
            
            // Rating
            if let rating = profile.rating {
                HStack(spacing: 6) {
                    ForEach(0..<5) { index in
                        Image(systemName: index < Int(rating) ? "star.fill" : "star")
                            .font(.system(size: 16))
                            .foregroundColor(.yellow)
                    }
                    Text(String(format: "%.1f", rating))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }
            
            // User Type Badges
            HStack(spacing: 12) {
                if profile.isDriver {
                    HStack(spacing: 6) {
                        Image(systemName: "car.fill")
                        Text("Driver")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(red: 128/255, green: 0, blue: 0))
                    .cornerRadius(20)
                }
                
                if profile.isRider {
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                        Text("Rider")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue)
                    .cornerRadius(20)
                }
            }
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - User Info Section
    private func userInfoSection(profile: UserProfileData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CONTACT INFORMATION")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                InfoRow(
                    icon: "envelope.fill",
                    title: "Email",
                    value: profile.email
                )
                
                if let phone = profile.phoneNumber {
                    InfoRow(
                        icon: "phone.fill",
                        title: "Phone",
                        value: phone
                    )
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Driver Status Section
    private func driverStatusSection(profile: UserProfileData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DRIVER INFORMATION")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                if let license = profile.driverLicense {
                    InfoRow(
                        icon: "creditcard.fill",
                        title: "License Number",
                        value: license
                    )
                }
                
                HStack {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(statusColor(profile.driverStatus))
                        .frame(width: 24)
                    
                    Text("Verification Status")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(statusText(profile.driverStatus))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(statusColor(profile.driverStatus))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(statusColor(profile.driverStatus).opacity(0.15))
                        .cornerRadius(8)
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Statistics Section
    private func statisticsSection(profile: UserProfileData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("STATISTICS")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            HStack(spacing: 12) {
                if profile.isDriver {
                    StatCard(
                        icon: "car.fill",
                        title: "As Driver",
                        value: "\(profile.totalRidesAsDriver ?? 0)",
                        color: Color(red: 128/255, green: 0, blue: 0)
                    )
                }
                
                if profile.isRider {
                    StatCard(
                        icon: "person.fill",
                        title: "As Rider",
                        value: "\(profile.totalRidesAsRider ?? 0)",
                        color: .blue
                    )
                }
                
                StatCard(
                    icon: "star.fill",
                    title: "Rating",
                    value: String(format: "%.1f", profile.rating ?? 0.0),
                    color: .yellow
                )
            }
        }
    }
    
    // MARK: - Sign Out Button
    private var signOutButton: some View {
        Button(action: { showingSignOutAlert = true }) {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                Text("Sign Out")
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.red)
            .cornerRadius(12)
            .shadow(color: Color.red.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .padding(.top, 20)
    }
    
    // MARK: - Helper Functions
    func loadProfile() {
        isLoading = true
        let service = supabaseService
        Task {
            do {
                let profile = try await service.getCurrentUserProfile()
                await MainActor.run {
                    userProfile = profile
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                }
                print("⚠️ Failed to load profile: \(error)")
            }
        }
    }
    
    func signOut() {
        let service = supabaseService
        Task {
            do {
                try await service.signOut()
            } catch {
                print("⚠️ Failed to sign out: \(error)")
            }
        }
    }
    
    func statusText(_ status: String?) -> String {
        guard let status = status else { return "None" }
        switch status {
        case "verified": return "Verified"
        case "pending": return "Pending"
        case "rejected": return "Rejected"
        default: return "None"
        }
    }
    
    func statusColor(_ status: String?) -> Color {
        guard let status = status else { return .gray }
        switch status {
        case "verified": return .green
        case "pending": return .orange
        case "rejected": return .red
        default: return .gray
        }
    }
}
