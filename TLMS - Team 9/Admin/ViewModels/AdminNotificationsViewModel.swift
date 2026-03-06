import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
class AdminNotificationsViewModel: ObservableObject {
    @Published var todayNotifications: [AdminNotificationModel] = []
    @Published var earlierNotifications: [AdminNotificationModel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func loadNotifications() {
        print("🔔 AdminNotificationsViewModel: Loading notifications from DB")
        isLoading = true
        
        Task {
            do {
                // Fetch from DB
                let allNotifs = try await NotificationService.shared.fetchNotifications()
                
                // Sort by Date (Descending)
                let sortedNotifs = allNotifs.sorted { $0.rawDate > $1.rawDate }
                
                // Split into "Today" and "Earlier"
                let (today, earlier) = splitNotificationsByDate(sortedNotifs)
                
                self.todayNotifications = today
                self.earlierNotifications = earlier
                
                print("✅ AdminNotificationsViewModel: Loaded \(today.count + earlier.count) items")
                
            } catch {
                print("❌ AdminNotificationsViewModel: Error loading notifications")
                dump(error)
                self.errorMessage = "Failed to load notifications"
            }
            
            self.isLoading = false
        }
    }
    
    // MARK: - Actions
    
    func markAllAsRead() {
        print("✅ AdminNotificationsViewModel: Marking all as read in DB")
        Task {
            do {
                try await NotificationService.shared.markAllAsRead()
                // Refresh list
                loadNotifications()
            } catch {
                errorMessage = "Failed to mark all as read"
            }
        }
    }
    
    func markAsRead(_ notification: AdminNotificationModel) {
        print("✅ AdminNotificationsViewModel: Marking \(notification.title) as read in DB")
        Task {
            do {
                try await NotificationService.shared.markAsRead(id: notification.id)
                // Optionally remove locally for immediate feedback
                withAnimation {
                    if let idx = todayNotifications.firstIndex(where: { $0.id == notification.id }) {
                        todayNotifications.remove(at: idx)
                    }
                    if let idx = earlierNotifications.firstIndex(where: { $0.id == notification.id }) {
                        earlierNotifications.remove(at: idx)
                    }
                }
            } catch {
                errorMessage = "Failed to mark as read"
            }
        }
    }
    
    // MARK: - Helpers
    
    private func splitNotificationsByDate(_ notifications: [AdminNotificationModel]) -> ([AdminNotificationModel], [AdminNotificationModel]) {
        let calendar = Calendar.current
        // let now = Date()
        
        var today: [AdminNotificationModel] = []
        var earlier: [AdminNotificationModel] = []
        
        for notif in notifications {
            if calendar.isDateInToday(notif.rawDate) {
                today.append(notif)
            } else {
                earlier.append(notif)
            }
        }
        return (today, earlier)
    }
    // MARK: - Realtime
    
    private var realtimeChannel: RealtimeChannelV2?
    
    func subscribeToRealtime() {
        print("🔔 AdminNotificationsViewModel: Subscribing to realtime updates")
        
        let channel = SupabaseService.shared.client.channel("admin_notifications")
        let changes = channel.postgresChange(
            InsertAction.self,
            schema: "public",
            table: "notifications",
            filter: "user_id=is.null"
        )
        
        Task {
            for await change in changes {
                print("🔔 AdminNotificationsViewModel: Received realtime notification")
                
                // Decode payload
                // change.record is [String: AnyJSON]
                if let title = change.record["title"]?.stringValue {
                     print("🔔 AdminNotificationsViewModel: Detected new notification: \(title)")
                }
                
                // Only Refresh list (Banner handled by Dashboard)
                loadNotifications()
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
                await SupabaseService.shared.client.removeChannel(channel)
            }
        }
    }
}
