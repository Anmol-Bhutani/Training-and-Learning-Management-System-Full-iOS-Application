import Foundation
import UserNotifications
import SwiftUI

class LocalNotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = LocalNotificationManager()
    
    override private init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                if granted {
                    print("✅ LocalNotificationManager: Permission granted")
                } else if let error = error {
                    print("❌ LocalNotificationManager: Permission error: \(error.localizedDescription)")
                } else {
                    print("⚠️ LocalNotificationManager: Permission denied")
                }
            }
        }
    }
    
    func sendNotification(title: String, message: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // nil trigger delivers immediately
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ LocalNotificationManager: Failed to schedule notification: \(error.localizedDescription)")
            } else {
                print("✅ LocalNotificationManager: Notification scheduled: \(title)")
            }
        }
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    
    // This allows the notification to show up as a banner even when the app is in the foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
