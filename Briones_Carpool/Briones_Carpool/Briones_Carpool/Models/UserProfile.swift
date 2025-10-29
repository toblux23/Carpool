//
//  UserProfile.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/24/25.
//
import Foundation

struct UserProfile: Identifiable, Codable {
    let id: UUID
    let email: String
    let fullName: String?
    let phoneNumber: String?
    let isDriver: Bool
    let isRider: Bool
    let driverLicense: String?
    let profileImageUrl: String?
    let licenseImageUrl: String?
    let rating: Double?
    let totalRidesAsDriver: Int?
    let totalRidesAsRider: Int?
    let bio: String?
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id, email, bio, rating
        case fullName = "full_name"
        case phoneNumber = "phone_number"
        case isDriver = "is_driver"
        case isRider = "is_rider"
        case driverLicense = "driver_license"
        case profileImageUrl = "profile_image_url"
        case licenseImageUrl = "license_image_url"
        case totalRidesAsDriver = "total_rides_as_driver"
        case totalRidesAsRider = "total_rides_as_rider"
        case createdAt = "created_at"
    }
}
