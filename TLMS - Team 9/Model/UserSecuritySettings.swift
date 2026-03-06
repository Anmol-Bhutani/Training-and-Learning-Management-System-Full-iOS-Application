

import Foundation

struct UserSecuritySettings: Codable {
    let id: UUID
    var two_factor_enabled: Bool
    var session_timeout: String
    var login_alerts_enabled: Bool
    var last_login: Date?
    var updated_at: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case two_factor_enabled
        case session_timeout
        case login_alerts_enabled
        case last_login
        case updated_at
    }
}
