

import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
final class LoginViewModel: ObservableObject {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var userProfile: UserProfile?
    @Published var requiresOTP: Bool = false
    @Published var pendingEmail: String = ""
    @Published var emailValidationMessage: String?
    @Published var isValidatingEmail = false
    @Published var isSuspended = false

    private let client = SupabaseService.shared.client

    func checkEmailExists(email: String) async {
        // Skip validation for empty or invalid emails
        guard !email.isEmpty, email.contains("@") else {
            emailValidationMessage = nil
            return
        }
        
        isValidatingEmail = true
        emailValidationMessage = nil
        
        do {
            // Standard fetch (subject to RLS)
            let profiles: [LearnerProfile] = try await client
                .from("learnerprofiles")
                .select("email, is_active")
                .eq("email", value: email)
                .execute()
                .value
            
            if let profile = profiles.first {
                if let isActive = profile.is_active, isActive == false {
                    // We don't block validation, but we can flag it if we want early warning
                    // But user asked for alert on Login attempt mostly.
                    // Let's set it here? No, user said "Email not found" should not show.
                    // The previous edit stopped showing "Email not found" for suspended.
                    // The alert is likely for the LOGIN attempt.
                    emailValidationMessage = nil 
                } else {
                    emailValidationMessage = nil
                }
            } else {
                // RLS hides suspended users (returns empty).
                // To allow them to see the suspension message AFTER login,
                // we DO NOT block them here with "Email not found".
                // We assume valid and let Auth handle the final check.
                emailValidationMessage = nil
            }
        } catch {
            print("❌ Error checking email:", error.localizedDescription)
            emailValidationMessage = nil
        }
        
        isValidatingEmail = false
    }

    func login(email: String, password: String) async {
        print("🔵 login() called")
        print("📧 Email:", email)

        isLoading = true
        errorMessage = nil
        isSuspended = false
        print("⏳ Loading started")
        
        defer { isLoading = false }

        do {
            // 1️⃣ PASSWORD LOGIN
            print("🟡 STEP 1: Attempting password login")
            try await AuthService.shared.login(email: email, password: password)
            print("✅ STEP 1 SUCCESS: Password login successful")

            // 2️⃣ FETCH PROFILE AND SECURITY SETTINGS
            print("👤 STEP 2: Fetching user profile and security settings")
            let userID = try await AuthService.shared.currentUserID()
            
            userProfile = try await client
                .from("learnerprofiles")
                .select()
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            let securitySettings: UserSecuritySettings = try await ProfileService.shared.fetchSecuritySettings(userID: userID)
            
            if securitySettings.two_factor_enabled {
                // 3️⃣ TRIGGER EMAIL OTP
                print("🔐 STEP 3: 2FA is ENABLED. Sending Email OTP.")
                pendingEmail = email
                try await AuthService.shared.sendEmailOTP(email: email)
                
                // 4️⃣ UPDATE UI STATE
                requiresOTP = true
                print("🔐 2FA REQUIRED: UI should now show OTP screen")
            } else {
                // 3️⃣ SKIP OTP AND ROUTE
                print("🟢 STEP 3: 2FA is DISABLED. Fast-tracking login.")
                
                if let isActive = userProfile?.is_active, isActive == false {
                    print("⛔️ ACCESS DENIED: User account is suspended")
                    await AuthService.shared.logout() // Ensure session is cleared
                    isSuspended = true
                    return
                }

                guard
                    let roleString = userProfile?.role.lowercased(),
                    let role = UserRole(rawValue: roleString)
                else {
                    print("❌ ROLE ERROR: Invalid or missing role in DB")
                    errorMessage = "Account role misconfigured"
                    return
                }

                RoleRouter.shared.configure(
                    role: role,
                    isAuthenticated: true
                )
                
                await ProfileService.shared.updateLastLogin(userID: userID)
                hasCompletedOnboarding = true
                print("🚀 LOGIN COMPLETE (No 2FA)")
            }

        } catch {
            print("❌ ERROR OCCURRED DURING login()")
            print("📛 Error.localizedDescription:", error.localizedDescription)
            dump(error)

            errorMessage = "Invalid email or password"
        }

        print("⏹️ Loading finished")
    }
    
    func verifyOTP(code: String) async {
        print("🔵 verifyOTP() called")
        print("🔢 Code:", code)

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            // 1️⃣ VERIFY OTP
            print("🟡 STEP 1: Verifying OTP token")
            try await AuthService.shared.verifyEmailOTP(email: pendingEmail, token: code)
            print("✅ STEP 1 SUCCESS: OTP verified")

            // 2️⃣ FETCH USER ID
            print("🟡 STEP 2: Fetching current user ID")
            let userID = try await AuthService.shared.currentUserID()
            print("🆔 User ID:", userID)

            // 3️⃣ FETCH PROFILE
            print("🟡 STEP 3: Fetching user profile")
            userProfile = try await client
                .from("learnerprofiles")
                .select()
                .eq("id", value: userID)
                .single()
                .execute()
                .value

            // 4️⃣ APPLY ROLE TO ROUTER
            
            // CHECK SUSPENSION
            if let isActive = userProfile?.is_active, isActive == false {
                print("⛔️ ACCESS DENIED: User account is suspended")
                await AuthService.shared.logout()
                isSuspended = true
                return
            }

            guard
                let roleString = userProfile?.role.lowercased(),
                let role = UserRole(rawValue: roleString)
            else {
                print("❌ ROLE ERROR: Invalid or missing role in DB")
                errorMessage = "Account role misconfigured"
                return
            }

            print("🟢 STEP 4: Applying role to RoleRouter →", role.rawValue)

            RoleRouter.shared.configure(
                role: role,
                isAuthenticated: true
            )
            
            await ProfileService.shared.updateLastLogin(userID: userID)
            
            requiresOTP = false
            hasCompletedOnboarding = true
            print("🚀 LOGIN COMPLETE")

        } catch {
            print("❌ ERROR OCCURRED DURING verifyOTP()")
            errorMessage = "Invalid or expired OTP code"
        }

    }
    
    func resendOTP() async {
        errorMessage = nil
        do {
            try await AuthService.shared.sendEmailOTP(email: pendingEmail)
            print("✅ OTP Resent")
        } catch {
            errorMessage = "Failed to resend code"
        }
    }
    
    func logout() async {
        print("🔵 logout() called")

        isLoading = true
        errorMessage = nil

        await AuthService.shared.logout()

        // Clear local state
        userProfile = nil
        isLoading = false

        print("✅ User logged out, local state cleared")
    }
}
