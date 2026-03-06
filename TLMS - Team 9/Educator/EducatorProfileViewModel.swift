

import Foundation
import Supabase
import SwiftUI
import Combine

@MainActor
final class EducatorProfileViewModel: ObservableObject {

    @Published var profile: EducatorProfileData?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let client = SupabaseService.shared.client

    func fetchProfile() {
        print("🟢 EducatorProfileViewModel.fetchProfile()")
        Task { await loadProfile() }
    }

    private func loadProfile() async {
        isLoading = true
        errorMessage = nil

        do {
            let session = try await client.auth.session
            let userID = session.user.id

            // 1. Fetch base profile (Must exist)
            let baseResponse: UserProfileResponse
            do {
                baseResponse = try await client
                    .from("learnerprofiles")
                    .select("id, first_name, last_name, email, role, department, avatar_url")
                    .eq("id", value: userID)
                    .single()
                    .execute()
                    .value
            } catch {
                print("❌ Base Profile Missing: \(error)")
                errorMessage = "Account not found. Please contact an admin."
                isLoading = false
                return
            }

            guard baseResponse.role.lowercased() == "educator" else {
                errorMessage = "Invalid account type for this dashboard"
                isLoading = false
                return
            }
            
            // 2. Fetch educator extension (Gracefully handle if missing)
            var extResponse: EducatorExtensionResponse
            do {
                extResponse = try await client
                    .from("educator_profiles")
                    .select()
                    .eq("id", value: userID)
                    .single()
                    .execute()
                    .value
            } catch {
                print("ℹ️ Educator extension missing, using defaults (Normal for first-time login)")
                extResponse = EducatorExtensionResponse(
                    id: userID,
                    bio: nil,
                    courses_count: 0,
                    learners_count: 0,
                    rating: 0.0
                )
            }

            profile = mapToUI(baseResponse, ext: extResponse)

        } catch {
            print("❌ ERROR loading educator profile")
            dump(error)
            errorMessage = "Unable to load profile. Please try again."
        }

        isLoading = false
    }

    func logOut() {
        Task {
            await AuthService.shared.logout()
            RoleRouter.shared.reset()
        }
    }

    private func mapToUI(_ r: UserProfileResponse, ext: EducatorExtensionResponse) -> EducatorProfileData {
        let avatarWithTimestamp = if let url = r.avatar_url, !url.isEmpty {
            url + "?t=\(Date().timeIntervalSince1970)"
        } else {
            ""
        }
        
        return EducatorProfileData(
            user: EducatorUser(
                id: r.id,
                name: "\(r.first_name) \(r.last_name ?? "")",
                email: r.email,
                department: r.department,
                avatarUrl: avatarWithTimestamp
            ),
            stats: EducatorStats(
                courses: ext.courses_count ?? 0,
                learners: ext.learners_count ?? 0,
                rating: ext.rating ?? 0.0
            ),
            bio: ext.bio ?? "No bio provided yet.",
            appInfo: EducatorAppInfo(
                version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
                build: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
            )
        )
    }
}
