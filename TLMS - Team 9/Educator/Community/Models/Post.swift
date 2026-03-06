

import Foundation

struct Post: Identifiable, Codable, Hashable {
    let id: UUID
    var content: String
    let authorId: UUID
    var groupId: UUID?
    var attachmentUrl: String?
    let createdAt: Date
    var likesCount: Int
    var commentsCount: Int
    
    // UI Helper properties (fetched via joins/additional queries)
    var authorName: String?
    var authorAvatarUrl: String?
    var isLikedByCurrentUser: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case content
        case authorId = "author_id"
        case groupId = "group_id"
        case attachmentUrl = "attachment_url"
        case createdAt = "created_at"
        case likesCount = "likes_count"
        case commentsCount = "comments_count"
        
        // Exclude transient properties from decoding if they aren't in the default select
        // or handle manually. For now, we keep them optional.
    }
    
    // Simplified init for creation
    init(id: UUID = UUID(), content: String, authorId: UUID, groupId: UUID? = nil, attachmentUrl: String? = nil, createdAt: Date = Date(), likesCount: Int = 0, commentsCount: Int = 0, authorName: String? = nil, authorAvatarUrl: String? = nil, isLikedByCurrentUser: Bool = false) {
        self.id = id
        self.content = content
        self.authorId = authorId
        self.groupId = groupId
        self.attachmentUrl = attachmentUrl
        self.createdAt = createdAt
        self.likesCount = likesCount
        self.commentsCount = commentsCount
        self.authorName = authorName
        self.authorAvatarUrl = authorAvatarUrl
        self.isLikedByCurrentUser = isLikedByCurrentUser
    }
}

// MARK: - UI Helpers for PostDiscussionView
extension Post {
    var avatarSystemName: String {
        "person.circle.fill" // Fallback since we use avatarUrl mostly
    }
    
    var timestamp: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }
    
    var shares: Int {
        get { 0 }
        set { } 
    }
    
    var didLike: Bool {
        get { isLikedByCurrentUser ?? false }
        set { isLikedByCurrentUser = newValue }
    }
    
    var likes: Int {
        get { likesCount }
        set { likesCount = newValue }
    }
    
    var comments: Int {
        get { commentsCount }
        set { commentsCount = newValue }
    }
    
    var author: String {
        authorName ?? "Unknown"
    }
    
    // Alias for UI use
    var attachment: String? {
        attachmentUrl
    }
    
    // For compatibility with PostDiscussionView expecting comments list on post
    var commentsList: [Comment] {
        get { [] } // We'll use the VM's comments list in the view instead
        set { }
    }
}
