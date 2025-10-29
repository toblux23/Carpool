//
//  main.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/18/25.
//

import SwiftUI

struct MainContainerView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    
    enum Tab {
        case home, dashboard, notifications, history, profile
    }

    @State private var selectedTab: Tab = .home
    @State private var unreadCount: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            // Main Content
            Group {
                switch selectedTab {
                case .home:
                    HomeView()
                case .dashboard:
                    DashboardView()
                case .notifications:
                    NotificationsView()
                case .history:
                    RideHistoryView()
                case .profile:
                    UserProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // Bottom Navigation Bar
            HStack(spacing: 0) {
                // Home Tab
                TabButton(
                    icon: selectedTab == .home ? "house.fill" : "house",
                    label: "Home",
                    isSelected: selectedTab == .home,
                    action: { selectedTab = .home }
                )
                
                // Dashboard Tab
                TabButton(
                    icon: selectedTab == .dashboard ? "car.fill" : "car",
                    label: "Dashboard",
                    isSelected: selectedTab == .dashboard,
                    action: { selectedTab = .dashboard }
                )
                
                // Notifications Tab
                TabButtonWithBadge(
                    icon: selectedTab == .notifications ? "bell.fill" : "bell",
                    label: "Notifications",
                    isSelected: selectedTab == .notifications,
                    badgeCount: unreadCount,
                    action: { selectedTab = .notifications }
                )
                
                // History Tab
                TabButton(
                    icon: selectedTab == .history ? "clock.fill" : "clock",
                    label: "History",
                    isSelected: selectedTab == .history,
                    action: { selectedTab = .history }
                )
                
                // Profile Tab
                TabButton(
                    icon: selectedTab == .profile ? "person.fill" : "person",
                    label: "Profile",
                    isSelected: selectedTab == .profile,
                    action: { selectedTab = .profile }
                )
            }
            .padding(.vertical, 8)
            .background(
                Color.white
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: -2)
            )
        }
        .edgesIgnoringSafeArea(.bottom)
        .onAppear {
            loadUnreadCount()
        }
        .onChange(of: selectedTab) { newTab in
            if newTab == .notifications {
                // Reload count when leaving notifications
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    loadUnreadCount()
                }
            }
        }
    }
    
    func loadUnreadCount() {
        Task {
            do {
                let count = try await supabaseService.fetchUnreadNotificationsCount()
                await MainActor.run {
                    unreadCount = count
                }
            } catch {
                print("⚠️ Failed to load unread count: \(error)")
            }
        }
    }
}

// MARK: - Tab Button Component
struct TabButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? Color(red: 128/255, green: 0, blue: 0) : .gray)
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? Color(red: 128/255, green: 0, blue: 0) : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Tab Button with Badge Component
struct TabButtonWithBadge: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let badgeCount: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundColor(isSelected ? Color(red: 128/255, green: 0, blue: 0) : .gray)
                    
                    if badgeCount > 0 {
                        Text("\(badgeCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(4)
                            .background(Color.red)
                            .clipShape(Circle())
                            .offset(x: 8, y: -8)
                    }
                }
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? Color(red: 128/255, green: 0, blue: 0) : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview{
    MainContainerView()
}

