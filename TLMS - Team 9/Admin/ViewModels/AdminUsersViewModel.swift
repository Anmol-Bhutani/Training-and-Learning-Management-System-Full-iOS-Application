import Foundation
import Supabase
import Combine

@MainActor
class AdminUsersViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var users: [AdminUserModel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Filtering properties
    @Published var selectedRegion: String = "All"
    @Published var allRegions: [String] = ["All"]
    
    func fetchUsers() async {
        print("👥 AdminUsersViewModel: Fetching all users from learnerprofiles table")
        isLoading = true
        errorMessage = nil

        do {
            struct ProfileResponse: Decodable {
                let id: UUID
                let first_name: String?
                let last_name: String?
                let email: String?
                let role: String?
                let department: String?
                let is_active: Bool?
            }

            let profiles: [ProfileResponse] = try await client
                .from("learnerprofiles")
                .select("id, first_name, last_name, email, role, department, is_active")
                .execute()
                .value

            // Fetch all locations to map regions
            let locations: [UserLocationData] = try await client
                .from("user_locations")
                .select()
                .execute()
                .value
            
            let locationMap = Dictionary(uniqueKeysWithValues: locations.map { ($0.user_id, $0) })

            self.users = profiles.map { profile in
                let firstName = profile.first_name ?? ""
                let lastName = profile.last_name ?? ""
                let fullName = [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
                
                let location = locationMap[profile.id]
                
                return AdminUserModel(
                    id: profile.id,
                    name: fullName.isEmpty ? "Unknown User" : fullName,
                    email: profile.email ?? "No Email",
                    role: (profile.role ?? "learner").lowercased(),
                    department: profile.department,
                    region: location?.region,
                    country: location?.country,
                    isActive: profile.is_active ?? true
                )
            }

            // Extract unique regions for the filter
            let extractedRegions = Set(users.compactMap { $0.region }).sorted()
            self.allRegions = ["All"] + extractedRegions

            self.users.sort { $0.name < $1.name }
            print("✅ AdminUsersViewModel: Loaded \(users.count) total users")

        } catch {
            print("❌ AdminUsersViewModel: Failed to fetch users")
            dump(error)
            errorMessage = "Failed to load users"
        }

        isLoading = false
    }
    
    func suspendUser(id: UUID) async -> Bool {
        print("⛔️ AdminUsersViewModel: Suspending user \(id)")
        return await updateUserStatus(id: id, isActive: false)
    }
    
    func reactivateUser(id: UUID) async -> Bool {
        print("✅ AdminUsersViewModel: Reactivating user \(id)")
        return await updateUserStatus(id: id, isActive: true)
    }
    
    // Helper to update status
    private func updateUserStatus(id: UUID, isActive: Bool) async -> Bool {
        isLoading = true
        do {
            try await client
                .from("learnerprofiles")
                .update(["is_active": isActive])
                .eq("id", value: id)
                .execute()

            print("✅ AdminUsersViewModel: Status updated successfully")
            await fetchUsers()
            return true
        } catch {
            print("❌ AdminUsersViewModel: Failed to update status")
            dump(error)
            errorMessage = "Failed to update status: \(error.localizedDescription)"
            isLoading = false
            return false
        }
    }


}


