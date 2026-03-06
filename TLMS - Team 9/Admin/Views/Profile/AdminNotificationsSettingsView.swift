import SwiftUI


struct AdminNotificationsSettingsView: View {
    @State private var pushNotifications = true
    @State private var emailNotifications = true
    @State private var courseUpdates = true
    @State private var newEnrollments = true
    @State private var systemAlerts = true
    @State private var weeklyReports = false
    @State private var userActivity = true
    @State private var courseApprovals = true
    
    var body: some View {
        Form {
            Section(header: Text("General")) {
                Toggle(isOn: $pushNotifications) {
                    Label("Push Notifications", systemImage: "app.badge")
                }
                
                Toggle(isOn: $emailNotifications) {
                    Label("Email Notifications", systemImage: "envelope")
                }
            }
            
            Section(header: Text("Activity Notifications")) {
                Toggle(isOn: $courseUpdates) {
                    HStack {
                        Image(systemName: "book.fill")
                            .foregroundColor(.blue)
                        Text("Course Updates")
                    }
                }
                
                Toggle(isOn: $newEnrollments) {
                    HStack {
                        Image(systemName: "person.badge.plus")
                            .foregroundColor(.green)
                        Text("New Enrollments")
                    }
                }
                
                Toggle(isOn: $courseApprovals) {
                    HStack {
                        Image(systemName: "checkmark.seal")
                            .foregroundColor(.orange)
                        Text("Course Approvals")
                    }
                }
                
                Toggle(isOn: $userActivity) {
                    HStack {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .foregroundColor(.purple)
                        Text("User Activity")
                    }
                }
            }
            
            Section(header: Text("System Notifications")) {
                Toggle(isOn: $systemAlerts) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text("System Alerts")
                    }
                }
                
                Toggle(isOn: $weeklyReports) {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.teal)
                        Text("Weekly Reports")
                    }
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            print("🔔 AdminNotificationsSettingsView: Settings appeared")
        }
    }
}
