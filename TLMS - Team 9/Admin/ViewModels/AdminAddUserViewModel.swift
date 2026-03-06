import Foundation
import Supabase
import Combine

@MainActor
class AdminAddUserViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    private let authService = AuthService.shared
    
    @Published var isCreating = false
    @Published var errorMessage: String?
    
    func createUser(firstName: String, lastName: String?, email: String, role: String, department: String?) async -> Bool {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        print("➕ AdminAddUserViewModel: Creating user with sanitized email: \(cleanEmail)")
        isCreating = true
        errorMessage = nil
        
        do {
            print("📝 Step 1: Creating auth user via direct API call for \(cleanEmail)")
            
            let signupURL = SupabaseService.shared.supabaseURL.appendingPathComponent("auth/v1/signup")
            var request = URLRequest(url: signupURL)
            request.httpMethod = "POST"
            request.addValue(SupabaseService.shared.supabaseKey, forHTTPHeaderField: "apikey")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")
            
            let tempPassword = UUID().uuidString
            let body = ["email": cleanEmail, "password": tempPassword]
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 500
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let msg = errorJson["msg"] as? String {
                    throw NSError(domain: "Auth", code: status, userInfo: [NSLocalizedDescriptionKey: msg])
                }
                throw NSError(domain: "Auth", code: status, userInfo: [NSLocalizedDescriptionKey: "Signup failed with status \(status)"])
            }
            
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let userIdString = (json?["user"] as? [String: Any])?["id"] as? String,
                  let userId = UUID(uuidString: userIdString) else {
                throw NSError(domain: "Auth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to parse User ID from response"])
            }
            
            print("✅ User created with ID: \(userId)")
            
            // 2. Create profile in learnerprofiles table
            print("📝 Step 2: Creating user profile")
            
            struct ProfileInsert: Encodable {
                let id: UUID
                let first_name: String
                let last_name: String
                let full_name: String
                let email: String
                let role: String
                let department: String?
                let is_active: Bool
            }
            
            let fullName = [firstName, lastName].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
            
            let profileData = ProfileInsert(
                id: userId,
                first_name: firstName,
                last_name: lastName ?? "",
                full_name: fullName.isEmpty ? firstName : fullName,
                email: cleanEmail,
                role: role.lowercased(),
                department: department,
                is_active: true
            )
            
            try await client
                .from("learnerprofiles")
                .insert(profileData)
                .execute()
            
            print("✅ Profile created successfully")
            
            // 3. Send password reset email
            print("📝 Step 3: Sending password reset email via direct API call to \(cleanEmail)")
            
            do {
                // Wait 2 seconds to avoid race conditions
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                
                let recoverURL = SupabaseService.shared.supabaseURL.appendingPathComponent("auth/v1/recover")
                var recoverRequest = URLRequest(url: recoverURL)
                recoverRequest.httpMethod = "POST"
                recoverRequest.addValue(SupabaseService.shared.supabaseKey, forHTTPHeaderField: "apikey")
                recoverRequest.addValue("application/json", forHTTPHeaderField: "Content-Type")
                
                let recoverBody: [String: Any] = [
                    "email": cleanEmail,
                    "gotrue_meta_security": ["captcha_token": nil]
                ]
                recoverRequest.httpBody = try JSONSerialization.data(withJSONObject: recoverBody)
                
                // Note: The redirectTo for password reset is usually handled in the Supabase Dashboard 
                // but we can try to append it if the API supports it. Standard Auth REST API uses Dashboard settings.
                
                let (recoverData, recoverResponse) = try await URLSession.shared.data(for: recoverRequest)
                
                if let httpResponse = recoverResponse as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                    print("✅ Password reset email API call succeeded")
                } else {
                    let status = (recoverResponse as? HTTPURLResponse)?.statusCode ?? 500
                    let errorJson = try? JSONSerialization.jsonObject(with: recoverData) as? [String: Any]
                    let msg = errorJson?["msg"] as? String ?? "Unknown error"
                    
                    if msg.contains("invalid") || msg.contains("email_address_invalid") {
                        print("❌ Error: Supabase rejects this email format: \(cleanEmail)")
                        errorMessage = "Supabase rejected the email '\(cleanEmail)'. Please verify the spelling (e.g., 'chitkara' vs 'chtikara')."
                    } else {
                        print("⚠️ Warning: Failed to send reset email (Status \(status)): \(msg)")
                    }
                }
            } catch {
                print("⚠️ Warning: Network error sending password reset email")
                dump(error)
            }
            
            isCreating = false
            return true
            
        } catch {
            print("❌ AdminAddUserViewModel: Failed to create user")
            dump(error)
            errorMessage = "Failed to create user: \(error.localizedDescription)"
            isCreating = false
            return false
        }
    }
}
