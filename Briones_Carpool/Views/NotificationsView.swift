import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var notifications: [AppNotification] = []
    @State private var isLoading = true
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerSection
                    
                    if isLoading {
                        Spacer()
                        ProgressView("Loading notifications...")
                            .progressViewStyle(CircularProgressViewStyle(tint: Color(red: 128/255, green: 0, blue: 0)))
                        Spacer()
                    } else if notifications.isEmpty {
                        emptyStateView
                    } else {
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(notifications) { notification in
                                    NotificationCard(
                                        notification: notification,
                                        onTap: {
                                            markAsRead(notification)
                                        },
                                        onDelete: {
                                            deleteNotification(notification)
                                        }
                                    )
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 16)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                loadNotifications()
            }
            .alert(isPresented: $showingAlert) {
                Alert(title: Text("Notifications"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Notifications")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                if !notifications.isEmpty {
                    Button(action: markAllAsRead) {
                        Text("Mark All Read")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)
            
            // Unread count
            if !notifications.isEmpty {
                let unreadCount = notifications.filter { !$0.isRead }.count
                if unreadCount > 0 {
                    HStack {
                        Text("\(unreadCount) unread notification\(unreadCount == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }
            }
            
            Divider()
        }
        .background(Color(.systemBackground))
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "bell.slash.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("No Notifications")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.primary)
            
            Text("You're all caught up!\nNotifications will appear here.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Helper Functions
    func loadNotifications() {
        isLoading = true
        let service = supabaseService
        Task {
            do {
                let fetchedNotifications = try await service.fetchMyNotifications()
                await MainActor.run {
                    notifications = fetchedNotifications
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    alertMessage = "Failed to load notifications: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func markAsRead(_ notification: AppNotification) {
        guard !notification.isRead else { return }
        
        let service = supabaseService
        Task {
            do {
                try await service.markNotificationAsRead(notificationId: notification.id)
                await MainActor.run {
                    if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
                        var updatedNotification = notification
                        var mutableNotification = notification
                        // Update local state
                        loadNotifications() // Reload to get updated state
                    }
                }
            } catch {
                print("⚠️ Failed to mark notification as read: \(error)")
            }
        }
    }
    
    func markAllAsRead() {
        let service = supabaseService
        Task {
            do {
                try await service.markAllNotificationsAsRead()
                await MainActor.run {
                    loadNotifications()
                    alertMessage = "All notifications marked as read"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to mark all as read: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
    
    func deleteNotification(_ notification: AppNotification) {
        let service = supabaseService
        Task {
            do {
                try await service.deleteNotification(notificationId: notification.id)
                await MainActor.run {
                    notifications.removeAll { $0.id == notification.id }
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to delete notification: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }
}

// MARK: - Notification Card
struct NotificationCard: View {
    let notification: AppNotification
    let onTap: () -> Void
    let onDelete: () -> Void
    
    private var iconColor: Color {
        switch notification.type.color {
        case "blue": return .blue
        case "green": return .green
        case "red": return .red
        case "orange": return .orange
        case "purple": return .purple
        default: return .gray
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: notification.type.icon)
                        .font(.system(size: 20))
                        .foregroundColor(iconColor)
                }
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(notification.title)
                        .font(.system(size: 15, weight: notification.isRead ? .medium : .bold))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                    
                    Text(notification.message)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                    
                    Text(formatDate(notification.createdAt))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Unread indicator
                if !notification.isRead {
                    Circle()
                        .fill(Color(red: 128/255, green: 0, blue: 0))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(16)
            .background(notification.isRead ? Color.white : Color(red: 128/255, green: 0, blue: 0).opacity(0.05))
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button(action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
    
    func formatDate(_ date: Date) -> String {
        let now = Date()
        let calendar = Calendar.current
        let components = calendar.dateComponents([.minute, .hour, .day], from: date, to: now)
        
        if let days = components.day, days > 0 {
            if days == 1 {
                return "Yesterday"
            } else if days < 7 {
                return "\(days) days ago"
            } else {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                return formatter.string(from: date)
            }
        } else if let hours = components.hour, hours > 0 {
            return "\(hours)h ago"
        } else if let minutes = components.minute, minutes > 0 {
            return "\(minutes)m ago"
        } else {
            return "Just now"
        }
    }
}
