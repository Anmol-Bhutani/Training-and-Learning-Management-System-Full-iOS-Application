

import Foundation
import SwiftUI
import Combine

@MainActor
class PostViewModel: ObservableObject {
    @Published var post: Post
    @Published var comments: [Comment] = []
    @Published var isLoadingComments = false
    
    // UI Helpers
    @Published var newCommentText = ""
    
    init(post: Post) {
        self.post = post
        Task { await loadComments() }
    }
    
    func loadComments() async {
        isLoadingComments = true
        do {
            let fetched = try await CommentService.shared.fetchComments(forPostId: post.id)
            self.comments = fetched
            // Sync comment count with actual data to correct any desync
            self.post.commentsCount = fetched.count
        } catch {
            print("Error loading comments: \(error)")
        }
        isLoadingComments = false
    }
    
    func toggleLike() {
        Task {
            do {
                let userId = try await AuthService.shared.currentUserID()
                let liked = try await PostService.shared.toggleLike(postId: post.id, userId: userId)
                
                // Optimistic update
                post.isLikedByCurrentUser = liked
                post.likesCount += liked ? 1 : -1
                
            } catch {
                print("Error toggling like: \(error)")
            }
        }
    }
    
    func share() {
        // Placeholder for share functionality
        // In a real app, this would trigger a share sheet via UIViewController or ShareLink
    }
    
    func addComment(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        Task {
            do {
                let userId = try await AuthService.shared.currentUserID()
                let newComment = try await CommentService.shared.addComment(postId: post.id, userId: userId, content: text)
                
                withAnimation {
                    comments.append(newComment)
                    post.commentsCount += 1
                }
            } catch {
                print("Error adding comment: \(error)")
            }
        }
    }
    
    func addReply(to commentId: UUID, text: String) {
        // Implement nested reply if needed, for now flat structure or similiar logic
        // We'll treat it as a comment with parentId
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        Task {
            do {
                let userId = try await AuthService.shared.currentUserID()
                let newComment = try await CommentService.shared.addComment(postId: post.id, userId: userId, content: text, parentId: commentId)
                
                 withAnimation {
                    comments.append(newComment)
                    post.commentsCount = comments.count
                }
            } catch {
                print("Error adding reply: \(error)")
            }
        }
    }
    
    func toggleCommentLike(_ commentId: UUID) {
        if let index = comments.firstIndex(where: { $0.id == commentId }) {
            // Optimistic update
            var comment = comments[index]
            let wasLiked = comment.didLike
            comment.didLike.toggle()
            comment.likes += wasLiked ? -1 : 1
            comments[index] = comment
             
            // Call API
            Task {
                do {
                    let userId = try await AuthService.shared.currentUserID()
                    _ = try await CommentService.shared.toggleLike(commentId: commentId, userId: userId)
                } catch {
                    print("Failed to toggle comment like: \(error)")
                    // Revert optimistic update? For now just log
                }
            }
        }
    }
    
    func deleteComment(_ commentId: UUID) {
        // Optimistic remove
        comments.removeAll { $0.id == commentId }
        post.commentsCount = comments.count
        
        Task {
            do {
                try await CommentService.shared.deleteComment(commentId: commentId)
            } catch {
                print("Error deleting comment: \(error)")
                await loadComments() // Revert on failure
            }
        }
    }
}
