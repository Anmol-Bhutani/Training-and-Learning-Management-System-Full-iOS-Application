
import Foundation
import Supabase
import SwiftUI
import Combine

@MainActor
final class ResetPasswordViewModel: ObservableObject {

    @Published var isSuccess = false
    @Published var errorMessage: String?

    func updatePassword(newPassword: String) async {

        print("🔵 updatePassword() called")
        print("🔐 New password length:", newPassword.count)

        errorMessage = nil
        isSuccess = false

        do {
            // 1️⃣ UPDATE PASSWORD IN SUPABASE AUTH
            print("🟡 STEP 1: Updating password in Supabase Auth")

            try await SupabaseService.shared.client.auth.update(
                user: .init(password: newPassword)
            )

            print("✅ STEP 1 SUCCESS: Password updated")

            // 2️⃣ FETCH CURRENT SESSION
            print("🟡 STEP 2: Fetching current session")

            let session = try await SupabaseService.shared.client.auth.session
            let userId = session.user.id
            print("🆔 User ID:", userId)

            // 3️⃣ OPTIONAL AUDIT LOG (SAFE)
            print("🟡 STEP 3: Updating last_password_reset")

            let timestamp = ISO8601DateFormatter().string(from: Date())

            try await SupabaseService.shared.client
                .from("learnerprofiles")
                .update([
                    "last_password_reset": timestamp
                ])
                .eq("id", value: userId)
                .execute()

            print("✅ STEP 3 SUCCESS: Audit updated")

            // 4️⃣ SIGN OUT (RECOMMENDED FOR BOTH FLOWS)
            print("🟡 STEP 4: Signing out user")

            try await SupabaseService.shared.client.auth.signOut()

            print("✅ STEP 4 SUCCESS: User signed out")

            // 5️⃣ RESET LOCAL AUTH STATE
            AuthService.shared.needsPasswordReset = false
            AuthService.shared.passwordFlow = .reset   // ✅ IMPORTANT
            isSuccess = true

            print("🎉 Password flow completed successfully")

        } catch {
            print("❌ ERROR in updatePassword()")
            print("📛 Error:", error.localizedDescription)
            dump(error)

            errorMessage = error.localizedDescription
        }
    }
}
