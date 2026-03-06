//
//  EditProfileViewModel.swift
//  TLMS - Team 9
//
//  Created by Akshit Goyal on 10/01/26.
//

import Foundation
import Supabase
import SwiftUI
import Combine
import _PhotosUI_SwiftUI

@MainActor
final class EditProfileViewModel: ObservableObject {

    // MARK: - Editable Fields
    @Published var firstName: String = ""
    @Published var lastName: String = ""
    @Published var email: String = ""          // 🔒 Read-only
    @Published var department: String = ""
    @Published var avatarUrl: String = ""
    @Published var phone: String = ""
    @Published var avatarCacheId: UUID = UUID()  // Force UI refresh on avatar change
    
    // Pending avatar (stored in memory until Save)
    private var pendingAvatarData: Data?  // Image data to upload on Save
    private var pendingAvatarUIImage: UIImage?  // For preview display

    // MARK: - UI State
    @Published var isLoading = false
    @Published var isSaving = false
    @Published var saveSuccess = false
    @Published var errorMessage: String?

    private let client = SupabaseService.shared.client

    // For change detection
    private var originalFirstName = ""
    private var originalLastName = ""
    private var originalDepartment = ""
    private var originalAvatarUrl = ""
    private var originalPhone = ""
    
    // Expose pending avatar for view
    var pendingAvatarImage: UIImage? {
        pendingAvatarUIImage
    }

    // MARK: - Init (IMPORTANT)
    init() {
        print("🟢 EditProfileViewModel initialized")
        // fetchProfile() called via .task in View
    }

    // MARK: - Fetch user from DB
    func fetchProfile() async {
        await loadProfile()
    }

    private func loadProfile() async {
        isLoading = true
        errorMessage = nil

        do {
            print("🟡 Fetching user profile for Edit screen")

            let userID = try await client.auth.session.user.id
            print("🆔 User ID:", userID)

            let response: UserProfileResponse = try await client
                .from("learnerprofiles")
                .select("""
                    id,
                    first_name,
                    last_name,
                    email,
                    role,
                    department,
                    avatar_url,
                    phone,
                    created_at,
                    last_password_reset
                """)
                .eq("id", value: userID)
                .single()
                .execute()
                .value

            print("✅ Profile fetched for edit")
            print("👤 Name: \(response.first_name) \(response.last_name ?? "")")
            print("📧 Email: \(response.email)")
            print("📱 Phone: \(response.phone ?? "nil")")
            print("🎓 Department: \(response.department ?? "nil")")
            print("🖼️ Avatar URL: \(response.avatar_url ?? "nil")")

            // Populate fields
            firstName = response.first_name
            lastName = response.last_name ?? ""
            email = response.email
            department = response.department ?? ""
            
            // Add timestamp for cache-busting consistency
            let baseAvatarUrl = response.avatar_url ?? ""
            avatarUrl = baseAvatarUrl.isEmpty ? "" : baseAvatarUrl + "?t=\(Date().timeIntervalSince1970)"
            
            phone = response.phone ?? ""

            print("💾 Fields populated - Name: \(firstName) \(lastName), Email: \(email), Phone: \(phone)")

            // Store originals
            originalFirstName = firstName
            originalLastName = lastName
            originalDepartment = department
            originalPhone = phone
            originalAvatarUrl = avatarUrl

        } catch {
            print("❌ Failed to fetch profile for edit")
            dump(error)
            errorMessage = "Unable to load profile."
        }

        isLoading = false
    }

    // MARK: - Validation
    var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty  // lastName is optional
    }

    var hasChanges: Bool {
        firstName != originalFirstName ||
        lastName != originalLastName ||
        department != originalDepartment ||
        phone != originalPhone ||
        pendingAvatarData != nil  // Avatar selected but not uploaded yet
    }

    // MARK: - Save profile (email excluded)
    func saveProfile() {
        guard hasChanges && isValid else {
            print("⚠️ Save blocked (no changes or invalid)")
            return
        }

        Task { await updateProfile() }
    }

    private func updateProfile() async {
        isSaving = true

        do {
            let userID = try await client.auth.session.user.id

            struct ProfileUpdate: Encodable {
                let first_name: String
                let last_name: String
                let department: String?
                let phone: String?
                let avatar_url: String?  // Include avatar if changed
            }

            print("🟡 Updating learner profile")
            
            // Upload avatar if pending
            var finalAvatarUrl = originalAvatarUrl
            if let avatarData = pendingAvatarData {
                print("📸 Uploading pending avatar to storage...")
                if let uploadedUrl = await uploadAvatarToStorage(data: avatarData) {
                    finalAvatarUrl = uploadedUrl
                    print("✅ Avatar uploaded: \(uploadedUrl)")
                }
            }

            try await client
                .from("learnerprofiles")
                .update(ProfileUpdate(
                    first_name: firstName,
                    last_name: lastName,
                    department: department.isEmpty ? nil : department,
                    phone: phone.isEmpty ? nil : phone,
                    avatar_url: finalAvatarUrl.isEmpty ? nil : finalAvatarUrl
                ))
                .eq("id", value: userID)
                .execute()

            // Update originals after successful save
            originalFirstName = firstName
            originalLastName = lastName
            originalDepartment = department
            originalPhone = phone
            originalAvatarUrl = finalAvatarUrl
            
            // Clear pending avatar
            pendingAvatarData = nil
            pendingAvatarUIImage = nil
            
            saveSuccess = true

            print("✅ Profile updated successfully")

        } catch {
            print("❌ Failed to update profile")
            dump(error)
        }

        isSaving = false
    }

    func uploadAvatar(from item: PhotosPickerItem?) async {
        guard let item else { return }

        do {
            print("🟡 Loading image from picker")

            guard let data = try await item.loadTransferable(type: Data.self) else {
                print("❌ Failed to load image data")
                return
            }
            
            // Store data in memory (don't upload to storage yet)
            pendingAvatarData = data
            pendingAvatarUIImage = UIImage(data: data)
            
            // Create local preview URL
            avatarCacheId = UUID()
            
            print("📸 Avatar loaded into memory (will upload on Save)")

        } catch {
            print("❌ Avatar loading failed")
            dump(error)
        }
    }
    
    // Upload avatar data to storage
    private func uploadAvatarToStorage(data: Data) async -> String? {
        do {
            let userID = try await client.auth.session.user.id
            let path = "\(userID.uuidString)/avatar.jpg"

            print("🟡 Uploading to storage: \(path)")

            try await client.storage
                .from("avatars")
                .upload(
                    path: path,
                    file: data,
                    options: FileOptions(
                        contentType: "image/jpeg",
                        upsert: true
                    )
                )

            let publicURL = try client.storage
                .from("avatars")
                .getPublicURL(path: path)

            return publicURL.absoluteString
            
        } catch {
            print("❌ Avatar upload to storage failed")
            dump(error)
            return nil
        }
    }

}
