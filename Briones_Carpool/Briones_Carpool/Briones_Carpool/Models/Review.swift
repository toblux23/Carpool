//
//  Review.swift
//  Briones_Carpool
//
//  Created by STUDENT on 10/28/25.
//
import Foundation

struct Review: Identifiable, Codable {
    let id: UUID
    let rideId: UUID
    let reviewerId: UUID
    let revieweeId: UUID
    let rating: Int
    let comment: String?
    let punctualityRating: Int?
    let communicationRating: Int?
    let cleanlinessRating: Int?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case rideId = "ride_id"
        case reviewerId = "reviewer_id"
        case revieweeId = "reviewee_id"
        case rating
        case comment
        case punctualityRating = "punctuality_rating"
        case communicationRating = "communication_rating"
        case cleanlinessRating = "cleanliness_rating"
        case createdAt = "created_at"
    }
}

struct CreateReviewRequest: Codable {
    let rideId: UUID
    let reviewerId: UUID
    let revieweeId: UUID
    let rating: Int
    let comment: String?
    let punctualityRating: Int
    let communicationRating: Int
    let cleanlinessRating: Int
    
    enum CodingKeys: String, CodingKey {
        case rideId = "ride_id"
        case reviewerId = "reviewer_id"
        case revieweeId = "reviewee_id"
        case rating
        case comment
        case punctualityRating = "punctuality_rating"
        case communicationRating = "communication_rating"
        case cleanlinessRating = "cleanliness_rating"
    }
}
