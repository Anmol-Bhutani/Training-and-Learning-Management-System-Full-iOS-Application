import Foundation

struct AdminUserModel: Identifiable, Decodable {
    let id: UUID
    let name: String
    let email: String
    let role: String
    let department: String?
    let region: String?
    let country: String?
    let isActive: Bool
    
    enum CodingKeys: String, CodingKey {
        case id
        case name = "full_name"
        case email
        case role
        case department 
        case region
        case country
        case isActive = "is_active"
    }
}
