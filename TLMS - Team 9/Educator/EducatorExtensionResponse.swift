
import Foundation

struct EducatorExtensionResponse: Codable {
    let id: UUID
    let bio: String?
    let courses_count: Int?
    let learners_count: Int?
    let rating: Double?
    
    enum CodingKeys: String, CodingKey {
        case id
        case bio
        case courses_count
        case learners_count
        case rating
    }
}

struct EducatorJoinedResponse: Decodable {
    let id: UUID
    let first_name: String
    let last_name: String?
    let email: String
    let role: String
    let department: String?
    let avatar_url: String?
    let educator_profiles: [EducatorExtensionResponse]? // Supabase returns an array for 1-to-1 joins if not specified
}
