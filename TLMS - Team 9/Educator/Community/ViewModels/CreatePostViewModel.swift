

import Foundation
import SwiftUI
import PhotosUI
import Combine
import Supabase

@MainActor
class CreatePostViewModel: ObservableObject {
    @Published var content = ""
    @Published var isPosting = false
    @Published var errorMessage: String?
    
    // Attachments
    @Published var attachmentUrl: String?
    
    // User Info
    @Published var authorName: String = "You"
    
    private let group: CommunityGroup?
    
    var groupName: String {
        group?.name ?? "Community"
    }
    
    init(group: CommunityGroup?) {
        self.group = group
        Task { await loadAuthorProfile() }
    }
    
    var canPost: Bool {
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func loadAuthorProfile() async {
        guard let userId = try? await AuthService.shared.currentUserID() else { return }
        
        do {
            struct Profile: Decodable {
                let first_name: String
                let last_name: String?
            }
            
            let profiles: [Profile] = try await SupabaseService.shared.client
                .from("learnerprofiles")
                .select("first_name, last_name")
                .eq("id", value: userId)
                .execute()
                .value
                
            if let profile = profiles.first {
                await MainActor.run {
                    self.authorName = "\(profile.first_name) \(profile.last_name ?? "")"
                }
            }
        } catch {
            print("Failed to load author profile: \(error)")
        }
    }
    
    func post(completion: @escaping (Post) -> Void) {
        guard let group = group else { return }
        
        Task {
            isPosting = true
            do {
                let userId = try await AuthService.shared.currentUserID()
                
                let newPost = try await PostService.shared.createPost(
                    content: content,
                    groupId: group.id,
                    authorId: userId,
                    attachmentUrl: attachmentUrl
                )
                
                completion(newPost)
            } catch {
                errorMessage = error.localizedDescription
                print("Error creating post: \(error)")
            }
            isPosting = false
        }
    }
}
