import Foundation
import Supabase
import Combine

@MainActor
class AdminDashboardViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var totalUsers: Int = 0
    @Published var activeCourses: Int = 0
    @Published var totalCourses: Int = 0
    @Published var pendingRequestsCount: Int = 0
    @Published var pendingApprovals: Int = 0
    @Published var unreadNotificationsCount: Int = 0
    @Published var systemHealth: Int = 98
    @Published var isLoading = false
    
    func fetchDashboardStats() async {
        print("📊 AdminDashboardViewModel: Fetching dashboard statistics")
        isLoading = true
        
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchTotalUsers() }
            group.addTask { await self.fetchCoursesStats() }
            group.addTask { await self.fetchPendingRequests() }
            group.addTask { await self.fetchUnreadNotifications() }
        }
        
        isLoading = false
        print("✅ AdminDashboardViewModel: Dashboard stats loaded")
    }
    
    private func fetchUnreadNotifications() async {
        print("🔔 AdminDashboardViewModel: Checking for unread notifications")
        do {
            let count = try await client
                .from("notifications")
                .select("*", head: true, count: .exact)
                .eq("is_read", value: false)
                .is("user_id", value: true) // value: true means IS NULL in this library version
                .execute()
                .count ?? 0
            
            unreadNotificationsCount = count
            print("✅ AdminDashboardViewModel: Unread notifications = \(count)")
        } catch {
            print("❌ AdminDashboardViewModel: Failed to fetch unread notifications")
            dump(error)
        }
    }
    
    private func fetchTotalUsers() async {
        print("👥 AdminDashboardViewModel: Counting total users")
        
        do {
            // Count all profiles in learnerprofiles (includes Learners, Educators, Admins)
            let count = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .execute()
                .count ?? 0
            
            totalUsers = count
            print("✅ AdminDashboardViewModel: Total users = \(totalUsers)")
            
        } catch {
            print("❌ AdminDashboardViewModel: Failed to fetch total users")
            dump(error)
        }
    }
    
    private func fetchCoursesStats() async {
        print("📚 AdminDashboardViewModel: Counting courses")
        
        do {
            // Create a struct for the response since we need to filter locally if we can't do multiple counts easily
            // Note: Efficient way is two separate count queries or one query and local filter if dataset small.
            // Using separate count queries for accuracy and simplicity with Supabase-swift
            
            // Active Courses
            let activeCount = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .eq("status", value: "active") // Assuming 'status' column exists based on user requirement
                .execute()
                .count ?? 0
            
            // Total Courses
            let totalCount = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .execute()
                .count ?? 0
            
            activeCourses = activeCount
            totalCourses = totalCount
            
            print("✅ AdminDashboardViewModel: Active courses = \(activeCourses), Total = \(totalCourses)")
            
        } catch {
            print("❌ AdminDashboardViewModel: Failed to fetch course stats")
            dump(error)
        }
    }
    
    private func fetchPendingRequests() async {
        print("⏳ AdminDashboardViewModel: Counting pending requests")
        
        do {
            // 1. Pending Course Approvals
            let pendingCourses = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .eq("status", value: "pending") // Verify 'pending' status value
                .execute()
                .count ?? 0
            
            // 2. Pending User Requests (if applicable, e.g. learners with role 'pending'?)
            // Based on user prompt "pendingApprovals = profiles.filter { $0.role.lowercased() == "pending" }.count"
            let pendingUsers = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "pending")
                .execute()
                .count ?? 0
                
            let totalPending = pendingCourses + pendingUsers
            pendingRequestsCount = totalPending
            
            // Also updating pendingApprovals for internal tracking if needed, or just use pendingRequestsCount
            pendingApprovals = pendingCourses // Keeping strictly course approvals here if needed, or total?
            // User requested "Pending Requests" on stat card, so logic:
            
            print("✅ AdminDashboardViewModel: Pending Requests = \(totalPending) (Courses: \(pendingCourses), Users: \(pendingUsers))")
            
        } catch {
            print("❌ AdminDashboardViewModel: Failed to fetch pending requests")
            dump(error)
        }
    }
    // MARK: - Realtime Notifications
    
    private var realtimeChannel: RealtimeChannelV2?
    
    func subscribeToRealtimeNotifications() {
        print("🔔 AdminDashboardViewModel: Subscribing to global notification updates")
        
        // Ensure channel name is unique or shared correctly. 
        // Using "global_admin_notifications" to distinguish from the specific view model if needed, but same channel is fine.
        let channel = client.channel("global_admin_notifications")
        let changes = channel.postgresChange(
            InsertAction.self,
            schema: "public",
            table: "notifications",
            filter: "user_id=is.null"
        )
        
        Task {
            for await change in changes {
                print("🔔 AdminDashboardViewModel: Received realtime notification")
                
                // 1. Trigger System Banner
                if let title = change.record["title"]?.stringValue,
                   let message = change.record["message"]?.stringValue {
                    print("🔔 Dashboard Triggering Local Notification: \(title)")
                    LocalNotificationManager.shared.sendNotification(title: title, message: message)
                }
                
                // 2. Refresh Unread Count
                await fetchUnreadNotifications() 
                // Also potentially refresh pending requests as they might differ
                await fetchPendingRequests()
            }
        }
        
        Task {
            await channel.subscribe()
            self.realtimeChannel = channel
        }
    }
    
    func unsubscribeFromRealtime() {
        if let channel = realtimeChannel {
            Task {
                await client.removeChannel(channel)
            }
        }
    }
}

// MARK: - Count Models
struct LearnerCount: Decodable {
    let id: UUID
}

struct EducatorCount: Decodable {
    let id: UUID
}

struct AdminCount: Decodable {
    let id: UUID
}

struct CourseCount: Decodable {
    let id: UUID
}
