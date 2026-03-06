
import Foundation
import Supabase

final class CommentService {
    static let shared = CommentService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    func fetchComments(forPostId postId: UUID) async throws -> [Comment] {
        struct CommentRow: Decodable {
            let id: UUID
            let post_id: UUID
            let author_id: UUID
            let content: String
            let parent_id: UUID?
            let created_at: Date
            let likes_count: Int?
        }
        
        let comments: [CommentRow] = try await client
            .from("comments")
            .select()
            .eq("post_id", value: postId)
            .order("created_at", ascending: true)
            .execute()
            .value
            
        guard !comments.isEmpty else { return [] }
        
        let authorIds = Set(comments.map { $0.author_id })
        
        struct AuthorProfile: Decodable {
            let id: UUID
            let first_name: String
            let last_name: String?
            let avatar_url: String?
        }
        
        let authors: [AuthorProfile] = try await client
            .from("learnerprofiles")
            .select("id, first_name, last_name, avatar_url")
            .in("id", values: Array(authorIds))
            .execute()
            .value
            
        let authorMap = Dictionary(uniqueKeysWithValues: authors.map { ($0.id, $0) })
        
        return comments.map { row in
            let author = authorMap[row.author_id]
            return Comment(
                id: row.id,
                postId: row.post_id,
                authorId: row.author_id,
                content: row.content,
                parentId: row.parent_id,
                createdAt: row.created_at,
                likesCount: row.likes_count ?? 0,
                didLike: false, // Default false until we add like checking logic similar to posts
                authorName: author.map { "\($0.first_name) \($0.last_name ?? "")".trimmingCharacters(in: .whitespaces) } ?? "Unknown",
                authorAvatarUrl: author?.avatar_url
            )
        }
    }
    
    func addComment(postId: UUID, userId: UUID, content: String, parentId: UUID? = nil) async throws -> Comment {
        struct NewComment: Encodable {
            let post_id: UUID
            let author_id: UUID
            let content: String
            let parent_id: UUID?
        }
        
        let newComment = NewComment(post_id: postId, author_id: userId, content: content, parent_id: parentId)
        
        struct CommentRow: Decodable {
            let id: UUID
            let post_id: UUID
            let author_id: UUID
            let content: String
            let parent_id: UUID?
            let created_at: Date
        }
        
        let response: [CommentRow] = try await client
            .from("comments")
            .insert(newComment)
            .select()
            .execute()
            .value
            
        guard let saved = response.first else {
             throw NSError(domain: "CommentService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to add comment"])
        }
        
        struct AuthorProfile: Decodable {
            let first_name: String
            let last_name: String?
            let avatar_url: String?
        }
        
        let author: [AuthorProfile] = try await client
            .from("learnerprofiles")
            .select("first_name, last_name, avatar_url")
            .eq("id", value: userId)
            .execute()
            .value
            
        let profile = author.first
        
        return Comment(
            id: saved.id,
            postId: saved.post_id,
            authorId: saved.author_id,
            content: saved.content,
            parentId: saved.parent_id,
            createdAt: saved.created_at,
            likesCount: 0,
            didLike: false,
            authorName: profile.map { "\($0.first_name) \($0.last_name ?? "")".trimmingCharacters(in: .whitespaces) } ?? "You",
            authorAvatarUrl: profile?.avatar_url
        )
    }
    
    func toggleLike(commentId: UUID, userId: UUID) async throws -> Bool {
        // check if liked
        struct LikeCheck: Decodable {
            let user_id: UUID
        }
        
        let existing: [LikeCheck] = try await client
            .from("comment_likes")
            .select("user_id")
            .eq("comment_id", value: commentId)
            .eq("user_id", value: userId)
            .execute()
            .value
            
        if existing.isEmpty {
            // Like
            struct NewLike: Encodable {
                let comment_id: UUID
                let user_id: UUID
            }
            try await client.from("comment_likes").insert(NewLike(comment_id: commentId, user_id: userId)).execute()
            return true
        } else {
            // Unlike
            try await client.from("comment_likes").delete().eq("comment_id", value: commentId).eq("user_id", value: userId).execute()
            return false
        }
    }
    
    func deleteComment(commentId: UUID) async throws {
        try await client
            .from("comments")
            .delete()
            .eq("id", value: commentId)
            .execute()
    }
}
