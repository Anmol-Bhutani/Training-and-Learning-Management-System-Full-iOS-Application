
import Foundation

struct UserProfile: Codable {
    let id: UUID
    let first_name: String
    let last_name: String?
    let email: String
    let role: String
    let department: String?
    let is_active: Bool?
}
