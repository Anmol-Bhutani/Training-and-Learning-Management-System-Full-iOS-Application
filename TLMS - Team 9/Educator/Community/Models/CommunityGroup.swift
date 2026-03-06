

import Foundation

struct CommunityGroup: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var category: String?
    var description: String?
    var createdBy: UUID?
    var createdAt: Date?
    var avatarUrl: String?
    
    // Derived/Computed properties or Join fields
    // Derived/Computed properties or Join fields
    var creatorName: String? = nil
    var membersCount: Int? = 0
    var isJoined: Bool? = false
    var lastActivityAt: Date? = nil
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case category
        case description
        case createdBy = "created_by"
        case createdAt = "created_at"
        case avatarUrl = "avatar_url"
    }
    
    init(id: UUID = UUID(), name: String, category: String? = nil, description: String? = nil, createdBy: UUID? = nil, createdAt: Date? = nil, avatarUrl: String? = nil, membersCount: Int? = 0, isJoined: Bool? = false, creatorName: String? = nil, lastActivityAt: Date? = nil) {
        self.id = id
        self.name = name
        self.category = category
        self.description = description
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.avatarUrl = avatarUrl
        self.membersCount = membersCount
        self.isJoined = isJoined
        self.creatorName = creatorName
        self.lastActivityAt = lastActivityAt
    }
}
