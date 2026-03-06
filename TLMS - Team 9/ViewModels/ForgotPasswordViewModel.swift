

import Foundation
import Supabase
import SwiftUI
import Combine

@MainActor
final class ForgotPasswordViewModel: ObservableObject {

    @Published var isLoading = false
    @Published var isSuccess = false
    @Published var errorMessage: String?

    func sendResetEmail(email: String) async {

        print("🔵 sendResetEmail() called")
        print("📧 Email:", email)

        isLoading = true
        isSuccess = false
        errorMessage = nil
        print("⏳ Loading started")

        do {
            print("🟡 STEP 1: Sending password reset email")

            try await SupabaseService.shared.client.auth.resetPasswordForEmail(
                email,
                redirectTo: URL(string: "io.supabase.user-management://login-callback")
            )

            print("✅ STEP 1 SUCCESS: Password reset email sent")
            print("📨 Check inbox for reset link")

            isSuccess = true

        } catch {
            print("❌ ERROR OCCURRED DURING sendResetEmail()")
            print("📛 Error.localizedDescription:", error.localizedDescription)
            print("📛 Full error dump:")
            dump(error)

            errorMessage = error.localizedDescription
        }

        isLoading = false
        print("⏹️ Loading finished")
    }
}
