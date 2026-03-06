

import Foundation
import SwiftUI
import Combine

@MainActor
class GroupDetailViewModel: ObservableObject {
    @Published var group: CommunityGroup
    @Published var posts: [Post] = []
    @Published var isLoadingPosts = false
    @Published var errorMessage: String?
    
    // Members
    @Published var members: [CommunityMemberProfile] = []
    @Published var membersCount: Int = 0
    @Published var currentUserId: UUID?
    
    init(group: CommunityGroup) {
        self.group = group
        // If membersCount is nil, default to 0. We will refresh it shortly.
        self.membersCount = group.membersCount ?? 0
        Task { 
            await loadCurrentUser()
            await loadPosts()
        }
    }
    
    func loadCurrentUser() async {
        let userId = try? await AuthService.shared.currentUserID()
        await MainActor.run {
            self.currentUserId = userId
        }
    }
    
    func loadPosts() async {
        isLoadingPosts = true
        do {
            var userId = currentUserId
            
            if userId == nil {
                userId = try? await AuthService.shared.currentUserID()
                if let newId = userId {
                    self.currentUserId = newId
                }
            }
            
            if let userId = userId {
                let fetched = try await PostService.shared.fetchPosts(forGroupId: group.id, userId: userId)
                self.posts = fetched
            } else {
                 print("Error: No user ID available for fetching posts")
            }
        } catch {
            print("Error loading posts: \(error)")
        }
        isLoadingPosts = false
    }
    
    func loadMembers() async {
        do {
            let fetchedMembers = try await CommunityService.shared.fetchGroupMembers(groupId: group.id)
            await MainActor.run {
                self.members = fetchedMembers
                self.membersCount = fetchedMembers.count
            }
        } catch {
             print("Error loading members: \(error)")
        }
    }
    
    func refresh() async {
        await loadPosts()
        await loadMembers()
    }
    
    func joinGroup() async {
        do {
            let userId = try await AuthService.shared.currentUserID()
            try await CommunityService.shared.joinGroup(groupId: group.id, userId: userId)
            
            await MainActor.run {
                group.isJoined = true
                self.membersCount += 1 // Optimistic
                // Sync with global list
                CommunityViewModel.shared.handleLocalJoin(groupId: group.id)
            }
            // Fetch real list to get name/avatar
            await loadMembers()
        } catch {
            print("Failed to join")
        }
    }
    
    func leaveGroup() async {
        do {
            let userId = try await AuthService.shared.currentUserID()
            
            // Prevent creator from leaving
            if group.createdBy == userId {
                print("Creator cannot leave the group")
                return // Or throw error to handle UI feedback
            }
            
            try await CommunityService.shared.leaveGroup(groupId: group.id, userId: userId)
            
            await MainActor.run {
                group.isJoined = false
                self.membersCount -= 1 // Optimistic
                // Sync with global list
                CommunityViewModel.shared.handleLocalLeave(groupId: group.id)
            }
            await loadMembers()
        } catch {
            print("Failed to leave")
        }
    }
    
    func updateGroup(name: String, description: String, image: UIImage?) async {
        do {
            // Check if user is admin/creator first if needed, though view hides button
            
            // TODO: Upload image if present
            var avatarUrl: String? = group.avatarUrl
            if let _ = image {
                 // Mock upload or implement real upload if Service available
                 // For now, we simulate success or keep existing if no real upload path
            }
            
            try await CommunityService.shared.updateGroup(
                groupId: group.id,
                name: name,
                description: description,
                avatarUrl: avatarUrl
            )
            
            await MainActor.run {
                group.name = name
                group.description = description
                // If we had a new URL, update it here
            }
        } catch {
            print("Failed to update group: \(error)")
            // Optionally set an error property for the view to show
        }
    }

    func createPost(content: String, attachmentUrl: String? = nil) async {
        guard !content.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        do {
            let userId = try await AuthService.shared.currentUserID()
            let newPost = try await PostService.shared.createPost(
                content: content,
                groupId: group.id,
                authorId: userId,
                attachmentUrl: attachmentUrl
            )
            
            await MainActor.run {
                self.posts.insert(newPost, at: 0)
            }
        } catch {
            print("Failed to create post: \(error)")
        }
    }
    
    func toggleLike(for post: Post) {
        // Optimistic Update
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        var updatedPost = posts[index]
        let isLiked = updatedPost.isLikedByCurrentUser ?? false
        
        updatedPost.isLikedByCurrentUser = !isLiked
        updatedPost.likesCount += isLiked ? -1 : 1
        posts[index] = updatedPost
        
        Task {
            do {
                let userId = try await AuthService.shared.currentUserID()
                try await PostService.shared.toggleLike(postId: post.id, userId: userId)
            } catch {
                print("Failed to toggle like: \(error)")
                // Revert if failed
                await MainActor.run {
                    if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                        self.posts[idx] = post
                    }
                }
            }
        }
    }

    func deleteGroup(completion: @escaping (Bool) -> Void) {
        Task {
            do {
                try await CommunityService.shared.deleteGroup(groupId: group.id)
                await MainActor.run {
                    completion(true)
                }
            } catch {
                print("Failed to delete group: \(error)")
                await MainActor.run {
                    completion(false)
                }
            }
        }
    }
    
    func removeMember(userId: UUID) async {
        do {
            try await CommunityService.shared.removeMember(groupId: group.id, userId: userId)
            await loadMembers() // Refresh list
        } catch {
            print("Failed to remove member: \(error)")
        }
    }
    
    func deletePost(post: Post) {
        // Optimistic remove
        withAnimation {
            posts.removeAll { $0.id == post.id }
        }
        
        Task {
            do {
                try await PostService.shared.deletePost(postId: post.id)
            } catch {
                print("Failed to delete post: \(error)")
                // Revert on failure
                await loadPosts()
            }
        }
    }
}
