import SwiftUI

struct NotificationItem: Identifiable, Codable {
    let id: String
    let title: String
    let context: String
    let createdAt: Date
    let isSystem: Bool
    var senderId: String? = nil
    var senderImageData: Data? = nil
    
    init(id: String, title: String, context: String, createdAt: Date, isSystem: Bool, senderId: String? = nil, senderImageData: Data? = nil) {
        self.id = id
        self.title = title
        self.context = context
        self.createdAt = createdAt
        self.isSystem = isSystem
        self.senderId = senderId
        self.senderImageData = senderImageData
    }
    
    enum CodingKeys: String, CodingKey {
        case id, title = "type", context
        case createdAt = "created_at"
        case isSystem = "is_system"
        case senderId = "sender_id"
    }
}

struct NotificationView: View {
    @EnvironmentObject var supabaseService: SupabaseService
    @State private var todayNotifications: [NotificationItem] = []
    @State private var pastWeekNotifications: [NotificationItem] = []
    @State private var isLoading = true

    var body: some View {
        VStack(alignment: .leading) {
            Text("Notification")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                .padding(.top, 40)
                .padding(.leading, 18)

            Text("Today")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                .padding(.leading, 22)
                .padding(.top, 10)

            if isLoading {
                ProgressView().padding()
            } else if todayNotifications.isEmpty {
                Text("No notifications today.")
                    .padding()
                    .foregroundColor(.gray)
            } else {
                ForEach(todayNotifications) { item in
                    NotificationCell(item: item)
                }
            }

            Text("Last 7 days")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                .padding(.leading, 22)
                .padding(.top, 10)

            if !isLoading && pastWeekNotifications.isEmpty {
                Text("No notifications in the last 7 days.")
                    .padding()
                    .foregroundColor(.gray)
            } else {
                ForEach(pastWeekNotifications) { item in
                    NotificationCell(item: item)
                }
            }
            Spacer()
        }
        .background(Color.white)
        .edgesIgnoringSafeArea(.bottom)
        .navigationBarBackButtonHidden(true)
        .onAppear(perform: loadNotifications)
    }

    func loadNotifications() {
        guard supabaseService.currentUser != nil else {
            isLoading = false
            return
        }

        Task {
            await MainActor.run {
                // TODO: Implement notifications with Supabase
                // For now, show sample data
                let sampleNotification = NotificationItem(
                    id: UUID().uuidString,
                    title: "system",
                    context: "Notifications will be implemented with Supabase",
                    createdAt: Date(),
                    isSystem: true,
                    senderId: nil,
                    senderImageData: nil
                )
                
                todayNotifications = [sampleNotification]
                pastWeekNotifications = []
                isLoading = false
            }
        }
    }
}

struct NotificationCell: View {
    let item: NotificationItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            if item.isSystem {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 54, height: 54)
                    .overlay(
                        Text("?")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                    )
            } else if let data = item.senderImageData,
                      let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 54, height: 54)
                    .clipShape(Circle())
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .frame(width: 54, height: 54)
                    .foregroundColor(.gray)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title.capitalized)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                Text(item.context)
                    .foregroundColor(.gray)
                    .font(.system(size: 16))
                Text(DateFormatter.localizedString(from: item.createdAt, dateStyle: .medium, timeStyle: .short))
                    .foregroundColor(.gray)
                    .font(.system(size: 16, weight: .bold))
            }
            Spacer()
            Image(systemName: "ellipsis")
                .foregroundColor(.black)
                .font(.system(size: 24))
                .padding(.top, 8)
        }
        .padding(.horizontal, 16)
    }
}
