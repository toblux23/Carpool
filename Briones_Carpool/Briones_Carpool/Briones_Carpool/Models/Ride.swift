//
//  Ride.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/29/25.
//
import Foundation

struct Ride: Identifiable, Codable {
    let id: UUID
    let driverId: UUID
    
    // Route information
    let fromLocation: String
    let toLocation: String
    let fromLatitude: Double?
    let fromLongitude: Double?
    let toLatitude: Double?
    let toLongitude: Double?
    
    // Timing
    let departureTime: Date
    let estimatedArrivalTime: Date?
    
    // Capacity and pricing
    let availableSeats: Int
    let totalSeats: Int
    let pricePerSeat: Double
    
    // Vehicle details
    let vehicleModel: String?
    let vehicleColor: String?
    let vehiclePlate: String?
    
    // Preferences
    let smokingAllowed: Bool
    let petsAllowed: Bool
    let luggageSpace: String?
    
    // Status
    let status: RideStatus
    let notes: String?
    let recurring: Bool
    let recurringDays: [String]?
    
    // Driver info (for display)
    var driverName: String?
    var driverRating: Double?
    var driverImageUrl: String?
    
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case driverId = "driver_id"
        case fromLocation = "from_location"
        case toLocation = "to_location"
        case fromLatitude = "from_latitude"
        case fromLongitude = "from_longitude"
        case toLatitude = "to_latitude"
        case toLongitude = "to_longitude"
        case departureTime = "departure_time"
        case estimatedArrivalTime = "estimated_arrival_time"
        case availableSeats = "available_seats"
        case totalSeats = "total_seats"
        case pricePerSeat = "price_per_seat"
        case vehicleModel = "vehicle_model"
        case vehicleColor = "vehicle_color"
        case vehiclePlate = "vehicle_plate"
        case smokingAllowed = "smoking_allowed"
        case petsAllowed = "pets_allowed"
        case luggageSpace = "luggage_space"
        case status
        case notes
        case recurring
        case recurringDays = "recurring_days"
        case driverName = "driver_name"
        case driverRating = "driver_rating"
        case driverImageUrl = "driver_image_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

// MARK: - Ride Status Enum
enum RideStatus: String, Codable {
    case scheduled = "scheduled"
    case inProgress = "in_progress"
    case completed = "completed"
    case cancelled = "cancelled"
    
    var displayText: String {
        switch self {
        case .scheduled: return "Scheduled"
        case .inProgress: return "In Progress"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        }
    }
    
    var color: String {
        switch self {
        case .scheduled: return "blue"
        case .inProgress: return "green"
        case .completed: return "gray"
        case .cancelled: return "red"
        }
    }
}

// MARK: - Create Ride Request
struct CreateRideRequest: Codable {
    let driverId: UUID
    let fromLocation: String
    let toLocation: String
    let fromLatitude: Double?
    let fromLongitude: Double?
    let toLatitude: Double?
    let toLongitude: Double?
    let departureTime: Date
    let estimatedArrivalTime: Date?
    let availableSeats: Int
    let totalSeats: Int
    let pricePerSeat: Double
    let vehicleModel: String?
    let vehicleColor: String?
    let vehiclePlate: String?
    let smokingAllowed: Bool
    let petsAllowed: Bool
    let luggageSpace: String?
    let status: String
    let notes: String?
    let recurring: Bool
    let recurringDays: [String]?
    
    enum CodingKeys: String, CodingKey {
        case driverId = "driver_id"
        case fromLocation = "from_location"
        case toLocation = "to_location"
        case fromLatitude = "from_latitude"
        case fromLongitude = "from_longitude"
        case toLatitude = "to_latitude"
        case toLongitude = "to_longitude"
        case departureTime = "departure_time"
        case estimatedArrivalTime = "estimated_arrival_time"
        case availableSeats = "available_seats"
        case totalSeats = "total_seats"
        case pricePerSeat = "price_per_seat"
        case vehicleModel = "vehicle_model"
        case vehicleColor = "vehicle_color"
        case vehiclePlate = "vehicle_plate"
        case smokingAllowed = "smoking_allowed"
        case petsAllowed = "pets_allowed"
        case luggageSpace = "luggage_space"
        case status
        case notes
        case recurring
        case recurringDays = "recurring_days"
    }
}
