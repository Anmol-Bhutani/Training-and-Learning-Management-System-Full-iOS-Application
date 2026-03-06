
import Foundation
import Supabase

final class PostService {
    static let shared = PostService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Fetch Posts
    
    // MARK: - DTOs
    
    private struct PostResponse: Decodable {
        let id: UUID
        let content: String
        let author_id: UUID
        let group_id: UUID?
        let attachment_url: String?
        let created_at: Date
        let likes_count: Int?
        let comments_count: Int?
        let author: AuthorProfile?
        
        struct AuthorProfile: Decodable {
            let first_name: String
            let last_name: String?
            let avatar_url: String?
        }
        
        var toDomain: Post {
            Post(
                id: id,
                content: content,
                authorId: author_id,
                groupId: group_id,
                attachmentUrl: attachment_url,
                createdAt: created_at,
                likesCount: likes_count ?? 0,
                commentsCount: comments_count ?? 0,
                authorName: author.map { "\($0.first_name) \($0.last_name ?? "")".trimmingCharacters(in: .whitespaces) } ?? "Unknown",
                authorAvatarUrl: author?.avatar_url
            )
        }
    }

    // MARK: - Fetch Posts
    
    // MARK: - Fetch Posts
    
    func fetchPosts(forGroupId groupId: UUID, userId: UUID) async throws -> [Post] {
        // 1. Fetch Posts (raw)
        struct PostRow: Decodable {
            let id: UUID
            let content: String
            let author_id: UUID
            let group_id: UUID?
            let attachment_url: String?
            let created_at: Date
            let likes_count: Int?
            let comments_count: Int?
        }
        
        let posts: [PostRow] = try await client
            .from("posts")
            .select()
            .eq("group_id", value: groupId)
            .order("created_at", ascending: false)
            .execute()
            .value
            
        guard !posts.isEmpty else { return [] }
        
        // 2. Fetch Authors and Likes in Parallel
        let authorIds = Set(posts.map { $0.author_id })
        let postIds = posts.map { $0.id }
        
        // Define structs for decoding
        struct AuthorProfile: Decodable {
            let id: UUID
            let first_name: String
            let last_name: String?
            let avatar_url: String?
        }
        
        struct LikeRow: Decodable {
            let post_id: UUID
        }
        
        // Async Fetching
        async let authorsTask: [AuthorProfile] = client
            .from("learnerprofiles")
            .select("id, first_name, last_name, avatar_url")
            .in("id", values: Array(authorIds))
            .execute()
            .value
            
        async let likesTask: [LikeRow] = client
            .from("post_likes")
            .select("post_id")
            .eq("user_id", value: userId)
            .in("post_id", values: postIds)
            .execute()
            .value
        
        // Await results
        let (authors, likes) = try await (authorsTask, likesTask)
        
        // Process results
        let authorMap = Dictionary(uniqueKeysWithValues: authors.map { ($0.id, $0) })
        let likedPostIds = Set(likes.map { $0.post_id })
        
        // 3. Map to Domain
        return posts.map { row in
            let author = authorMap[row.author_id]
            return Post(
                id: row.id,
                content: row.content,
                authorId: row.author_id,
                groupId: row.group_id,
                attachmentUrl: row.attachment_url,
                createdAt: row.created_at,
                likesCount: row.likes_count ?? 0,
                commentsCount: row.comments_count ?? 0,
                authorName: author.map { "\($0.first_name) \($0.last_name ?? "")".trimmingCharacters(in: .whitespaces) } ?? "Unknown", authorAvatarUrl: author?.avatar_url, isLikedByCurrentUser: likedPostIds.contains(row.id)
            )
        }
    }
    
    // MARK: - Create Post
    
    func createPost(content: String, groupId: UUID, authorId: UUID, attachmentUrl: String? = nil) async throws -> Post {
        struct NewPost: Encodable {
            let content: String
            let group_id: UUID
            let author_id: UUID
            let attachment_url: String?
        }
        
        let newPost = NewPost(content: content, group_id: groupId, author_id: authorId, attachment_url: attachmentUrl)
        
        // 1. Insert Post
        struct PostRow: Decodable {
            let id: UUID
            let content: String
            let author_id: UUID
            let group_id: UUID?
            let attachment_url: String?
            let created_at: Date
        }
        
        let response: [PostRow] = try await client
            .from("posts")
            .insert(newPost)
            .select() // Simple select, no joins
            .execute()
            .value
            
        guard let savedPost = response.first else {
             throw NSError(domain: "PostService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to create post"])
        }
        
        // 2. Fetch Author (for local display)
        struct AuthorProfile: Decodable {
            let first_name: String
            let last_name: String?
            let avatar_url: String?
        }
        
        let author: [AuthorProfile] = try await client
            .from("learnerprofiles")
            .select("first_name, last_name, avatar_url")
            .eq("id", value: authorId)
            .execute()
            .value
            
        let profile = author.first
        
        return Post(
            id: savedPost.id,
            content: savedPost.content,
            authorId: savedPost.author_id,
            groupId: savedPost.group_id,
            attachmentUrl: savedPost.attachment_url,
            createdAt: savedPost.created_at,
            likesCount: 0,
            commentsCount: 0,
            authorName: profile.map { "\($0.first_name) \($0.last_name ?? "")".trimmingCharacters(in: .whitespaces) } ?? "You",
            authorAvatarUrl: profile?.avatar_url
        )
    }
    
    // MARK: - Likes
    
    func toggleLike(postId: UUID, userId: UUID) async throws -> Bool {
        // check if liked
        struct LikeCheck: Decodable {
            let user_id: UUID
        }
        
        let existing: [LikeCheck] = try await client
            .from("post_likes")
            .select("user_id")
            .eq("post_id", value: postId)
            .eq("user_id", value: userId)
            .execute()
            .value
            
        if existing.isEmpty {
            // Like
            struct NewLike: Encodable {
                let post_id: UUID
                let user_id: UUID
            }
            try await client.from("post_likes").insert(NewLike(post_id: postId, user_id: userId)).execute()
            return true
        } else {
            // Unlike
            try await client.from("post_likes").delete().eq("post_id", value: postId).eq("user_id", value: userId).execute()
            return false
        }
    }
    func deletePost(postId: UUID) async throws {
       
        try await client
            .from("posts")
            .delete()
            .eq("id", value: postId)
            .execute()
    }
}
