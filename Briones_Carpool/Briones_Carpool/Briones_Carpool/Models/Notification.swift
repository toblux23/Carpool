import Foundation

// MARK: - Notification Model
struct AppNotification: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    let type: NotificationType
    let title: String
    let message: String
    let relatedRideId: UUID?
    let relatedRequestId: UUID?
    let isRead: Bool
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case type
        case title
        case message
        case relatedRideId = "related_ride_id"
        case relatedRequestId = "related_request_id"
        case isRead = "is_read"
        case createdAt = "created_at"
    }
}

// MARK: - Notification Type
enum NotificationType: String, Codable {
    case rideRequest = "ride_request"
    case requestAccepted = "request_accepted"
    case requestRejected = "request_rejected"
    case requestCancelled = "request_cancelled"
    case rideUpdated = "ride_updated"
    case rideCancelled = "ride_cancelled"
    case rideReminder = "ride_reminder"
    
    var icon: String {
        switch self {
        case .rideRequest:
            return "bell.badge.fill"
        case .requestAccepted:
            return "checkmark.circle.fill"
        case .requestRejected:
            return "xmark.circle.fill"
        case .requestCancelled:
            return "xmark.circle"
        case .rideUpdated:
            return "info.circle.fill"
        case .rideCancelled:
            return "exclamationmark.triangle.fill"
        case .rideReminder:
            return "clock.fill"
        }
    }
    
    var color: String {
        switch self {
        case .rideRequest:
            return "blue"
        case .requestAccepted:
            return "green"
        case .requestRejected:
            return "red"
        case .requestCancelled:
            return "orange"
        case .rideUpdated:
            return "blue"
        case .rideCancelled:
            return "red"
        case .rideReminder:
            return "purple"
        }
    }
}

// MARK: - Create Notification Data
struct CreateNotificationData: Codable {
    let userId: UUID
    let type: String
    let title: String
    let message: String
    let relatedRideId: UUID?
    let relatedRequestId: UUID?
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case type
        case title
        case message
        case relatedRideId = "related_ride_id"
        case relatedRequestId = "related_request_id"
    }
}
