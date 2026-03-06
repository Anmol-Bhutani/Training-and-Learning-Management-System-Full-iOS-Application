

import Foundation

struct Comment: Identifiable, Codable, Hashable {
    let id: UUID
    let postId: UUID
    let authorId: UUID
    var content: String
    var parentId: UUID?
    let createdAt: Date
    
    var likesCount: Int = 0
    var didLike: Bool = false
    
    // UI Helpers
    var authorName: String?
    var authorAvatarUrl: String?
    var replies: [Comment]? // for nested UI

    enum CodingKeys: String, CodingKey {
        case id
        case postId = "post_id"
        case authorId = "author_id"
        case content
        case parentId = "parent_id"
        case createdAt = "created_at"
        case likesCount = "likes_count" // If mapped from DB or manual init
    }
}

// MARK: - UI Helpers for PostDiscussionView
extension Comment {
    var avatarSystemName: String {
        "person.circle.fill"
    }
    
    var author: String {
        authorName ?? "Unknown"
    }
    
    var text: String {
        content
    }
    
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }
    
    // Legacy support wrappers if needed, but prefer accessing likesCount directly
    var likes: Int {
        get { likesCount }
        set { likesCount = newValue }
    }
}

