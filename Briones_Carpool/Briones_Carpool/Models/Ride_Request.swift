//
//  Ride_Request.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/30/25.
//
import Foundation

struct RideRequest: Identifiable, Codable {
    let id: UUID
    let rideId: UUID
    let riderId: UUID
    
    // Request details
    let seatsRequested: Int
    let message: String?
    let totalPrice: Double?
    
    // Status
    let status: RequestStatus
    let rejectionReason: String?
    
    // Requester info (populated from join/fetch)
    var requesterName: String?
    var requesterImageUrl: String?
    var requesterImageData: Data? // For local caching only
    
    // Timestamps
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case rideId = "ride_id"
        case riderId = "rider_id"
        case seatsRequested = "seats_requested"
        case message
        case totalPrice = "total_price"
        case status
        case rejectionReason = "rejection_reason"
        case requesterName = "requester_name"
        case requesterImageUrl = "requester_image_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// MARK: - Request Status
enum RequestStatus: String, Codable {
    case pending = "pending"
    case accepted = "accepted"
    case rejected = "rejected"
    case cancelled = "cancelled"
    
    var displayText: String {
        switch self {
        case .pending: return "Pending"
        case .accepted: return "Accepted"
        case .rejected: return "Rejected"
        case .cancelled: return "Cancelled"
        }
    }
    
    var icon: String {
        switch self {
        case .pending: return "clock.fill"
        case .accepted: return "checkmark.circle.fill"
        case .rejected: return "xmark.circle.fill"
        case .cancelled: return "xmark.circle"
        }
    }
}

// MARK: - Create Request Model
struct CreateRideRequestData: Codable {
    let rideId: UUID
    let riderId: UUID
    let seatsRequested: Int
    let message: String?
    let totalPrice: Double
    let status: String
    
    enum CodingKeys: String, CodingKey {
        case rideId = "ride_id"
        case riderId = "rider_id"
        case seatsRequested = "seats_requested"
        case message
        case totalPrice = "total_price"
        case status
    }
}
