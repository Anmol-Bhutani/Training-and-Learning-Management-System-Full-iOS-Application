

import Foundation

struct UserProfileResponse: Decodable {
    let id: UUID
    let first_name: String
    let last_name: String?
    let email: String
    let role: String
    let department: String?
    let avatar_url: String?
    let phone: String?
    let created_at: Date?
    let last_password_reset: Date?
}
