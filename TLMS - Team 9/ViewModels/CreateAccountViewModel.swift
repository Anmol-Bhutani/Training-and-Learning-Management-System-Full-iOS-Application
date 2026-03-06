import Foundation
import SwiftUI
import Supabase
import Combine

@MainActor
final class CreateAccountViewModel: ObservableObject {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    @Published var isLoading = false
    @Published var isSuccess = false
    @Published var errorMessage: String?

    func createAccount(
        firstName: String,
        lastName: String,
        email: String,
        password: String,
        confirmPassword: String,
        accountType: String,
        department: String
    ) async {

        print("🔵 createAccount() called")
        print("📧 Email:", email)
        print("👤 Name:", firstName, lastName)
        print("🎭 Account Type:", accountType)
        print("🏫 Department:", department)

        guard password == confirmPassword else {
            errorMessage = "Passwords do not match"
            print("🔴 Password mismatch")
            return
        }

        isLoading = true
        errorMessage = nil
        print("⏳ Loading started")

        do {
            // 1️⃣ Signup
            print("🟡 STEP 1: Calling signup")
            _ = try await AuthService.shared.signup(
                email: email,
                password: password
            )
            print("✅ STEP 1 SUCCESS: Signup completed")

            // 2️⃣ Fetch session
            print("🟡 STEP 2: Fetching session")
            let session = try await SupabaseService.shared.client.auth.session
            let userID = session.user.id
            print("🆔 User ID:", userID)

            // 3️⃣ Insert profile (EMAIL INCLUDED)
            print("🟡 STEP 3: Creating profile")


            try await ProfileService.shared.createProfile(
                userID: userID,
                email: email,
                firstName: firstName,
                lastName: lastName.isEmpty ? nil : lastName,  // Pass nil if empty
                role: accountType.lowercased(),
                department: department
            )

            print("✅ STEP 3 SUCCESS: Profile inserted")
            isSuccess = true
            hasCompletedOnboarding = true
            
            // ✅ Sign out immediately so user is redirected to Login screen
            await AuthService.shared.logout()

        } catch {
            print("❌ ERROR OCCURRED DURING createAccount()")
            dump(error)
            errorMessage = error.localizedDescription
        }

        isLoading = false
        print("⏹️ Loading finished")
    }
}
