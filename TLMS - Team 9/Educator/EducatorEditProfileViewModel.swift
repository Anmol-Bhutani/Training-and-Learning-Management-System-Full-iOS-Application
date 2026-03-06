
import Foundation
import Supabase
import SwiftUI
import PhotosUI
import Combine

@MainActor
final class EducatorEditProfileViewModel: ObservableObject {
    
    @Published var firstName: String = ""
    @Published var lastName: String = ""
    @Published var email: String = ""
    @Published var phone: String = ""
    @Published var department: String = ""
    @Published var bio: String = ""
    @Published var avatarUrl: String = ""
    @Published var pendingAvatarImage: UIImage?
    
    @Published var isLoading = false
    @Published var saveSuccess = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    private var initialData: [String: Any] = [:]

    var hasChanges: Bool {
        firstName != (initialData["first_name"] as? String ?? "") ||
        lastName != (initialData["last_name"] as? String ?? "") ||
        phone != (initialData["phone"] as? String ?? "") ||
        department != (initialData["department"] as? String ?? "") ||
        bio != (initialData["bio"] as? String ?? "") ||
        pendingAvatarImage != nil
    }
    
    var isValid: Bool {
        !firstName.isEmpty  // lastName is optional
    }

    func fetchProfile() async {
        isLoading = true
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // 1. Base Info
            let base: UserProfileResponse = try await client
                .from("learnerprofiles")
                .select()
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            // 2. Extra Info (Allow failure if record not created yet, default to empty)
            var extBio = ""
            var extAvatar = base.avatar_url ?? ""
            
            do {
                let ext: EducatorExtensionResponse = try await client
                    .from("educator_profiles")
                    .select()
                    .eq("id", value: userID)
                    .single()
                    .execute()
                    .value
                extBio = ext.bio ?? ""
            } catch {
                print("ℹ️ No educator extension found yet, using defaults")
            }
            

            firstName = base.first_name
            lastName = base.last_name ?? ""
            email = base.email
            phone = base.phone ?? ""
            department = base.department ?? ""
            bio = extBio
            avatarUrl = extAvatar
            
            initialData = [
                "first_name": firstName,
                "last_name": lastName,
                "phone": phone,
                "department": department,
                "bio": bio,
                "avatar_url": avatarUrl
            ]
        } catch {
            print("❌ Failed to fetch profile for editing")
            dump(error)
        }
        isLoading = false
    }

    func saveProfile() {
        Task {
            isLoading = true
            do {
                let userID = try await AuthService.shared.currentUserID()
                
                struct BaseUpdate: Encodable {
                    let first_name: String
                    let last_name: String
                    let phone: String?
                    let department: String?
                    var avatar_url: String?
                }
                
                struct ExtensionUpdate: Encodable {
                    let id: UUID
                    let bio: String?
                }
                
                var finalAvatarUrl: String? = (initialData["avatar_url"] as? String) ?? (avatarUrl.isEmpty ? nil : avatarUrl)
                
                if let image = pendingAvatarImage {
                    let fileName = "\(userID)/avatar_\(Int(Date().timeIntervalSince1970)).jpg"
                    if let imageData = image.jpegData(compressionQuality: 0.5) {
                        try await client.storage
                            .from("avatars")
                            .upload(
                                path: fileName,
                                file: imageData,
                                options: FileOptions(contentType: "image/jpeg", upsert: true)
                            )
                        
                        let publicURL = try client.storage
                            .from("avatars")
                            .getPublicURL(path: fileName)
                        
                        finalAvatarUrl = publicURL.absoluteString
                    }
                }
                
                // 1. Update Base Info
                let baseUpdate = BaseUpdate(
                    first_name: firstName,
                    last_name: lastName,
                    phone: phone.isEmpty ? nil : phone,
                    department: department.isEmpty ? nil : department,
                    avatar_url: finalAvatarUrl
                )
                
                try await client
                    .from("learnerprofiles")
                    .update(baseUpdate)
                    .eq("id", value: userID)
                    .execute()
                
                // 2. Update/Upsert Educator Info
                let extUpdate = ExtensionUpdate(
                    id: userID,
                    bio: bio.isEmpty ? nil : bio
                )
                
                try await client
                    .from("educator_profiles")
                    .upsert(extUpdate)
                    .execute()
                
                saveSuccess = true
            } catch {
                print("❌ Failed to save profile")
                dump(error)
                errorMessage = "Failed to save profile"
            }
            isLoading = false
        }
    }
    
    func uploadAvatar(from item: PhotosPickerItem?) async {
        guard let item = item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            pendingAvatarImage = image
        }
    }
}
