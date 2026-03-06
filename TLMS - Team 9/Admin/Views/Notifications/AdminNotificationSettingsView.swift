import SwiftUI
import UserNotifications

struct AdminNotificationSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    // Master switch to enable/disable all notifications
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    
    // Individual notification toggles
    @AppStorage("pushNotifications") private var pushNotifications = true
    @AppStorage("emailNotifications") private var emailNotifications = true
    @AppStorage("courseUpdates") private var courseUpdates = true
    @AppStorage("newEnrollments") private var newEnrollments = true
    @AppStorage("courseApprovals") private var courseApprovals = true
    @AppStorage("userActivity") private var userActivity = true
    @AppStorage("systemAlerts") private var systemAlerts = true
    @AppStorage("weeklyReports") private var weeklyReports = false
    
    // State for showing toast message
    @State private var showToast = false
    @State private var toastMessage = ""
    
    // State for showing system permission alert
    @State private var showSystemPermissionAlert = false
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Master Enable Notifications Switch
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Master Control")
                            .font(.system(.headline, design: .rounded))
                            .foregroundColor(themeManager.colors.textPrimary)
                            .padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            HStack(spacing: 16) {
                                Image(systemName: "bell.badge.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(notificationsEnabled ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                                    .frame(width: 32, height: 32)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Enable Notifications")
                                        .font(.system(.body, design: .rounded).weight(.semibold))
                                        .foregroundColor(themeManager.colors.textPrimary)
                                    Text("Master switch to control all notifications")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                }
                                
                                Spacer()
                                
                                Toggle("", isOn: $notificationsEnabled)
                                    .labelsHidden()
                                    .tint(themeManager.colors.statusSuccess)
                                    .onChange(of: notificationsEnabled) { oldValue, newValue in
                                        handleMasterSwitchChange(newValue)
                                    }
                            }
                            .padding(16)
                        }
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                        .padding(.horizontal)
                    }
                    
                    // General Notifications Section
                    if notificationsEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("General")
                                .font(.system(.headline, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .padding(.horizontal)
                            
                            VStack(spacing: 0) {
                                // Push Notifications - Check system permissions when toggled
                                NotificationToggleRow(
                                    icon: "app.badge.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.accentBlue : themeManager.colors.textMuted,
                                    title: "Push Notifications",
                                    isOn: $pushNotifications,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                                .onChange(of: pushNotifications) { oldValue, newValue in
                                    if newValue && notificationsEnabled {
                                        checkSystemNotificationPermissions()
                                    }
                                }
                                
                                Divider()
                                    .padding(.leading, 60)
                                    .background(themeManager.colors.borderColor)
                                
                                // Email Notifications
                                NotificationToggleRow(
                                    icon: "envelope.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.accentBlue : themeManager.colors.textMuted,
                                    title: "Email Notifications",
                                    isOn: $emailNotifications,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                            }
                            .background(themeManager.colors.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
                            )
                            .padding(.horizontal)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        
                        // Activity Notifications Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Activity Notifications")
                                .font(.system(.headline, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .padding(.horizontal)
                            
                            VStack(spacing: 0) {
                                // Course Updates
                                NotificationToggleRow(
                                    icon: "book.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.accentBlue : themeManager.colors.textMuted,
                                    title: "Course Updates",
                                    isOn: $courseUpdates,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                                
                                Divider()
                                    .padding(.leading, 60)
                                    .background(themeManager.colors.borderColor)
                                
                                // New Enrollments
                                NotificationToggleRow(
                                    icon: "person.crop.circle.badge.checkmark",
                                    iconColor: notificationsEnabled ? themeManager.colors.statusSuccess : themeManager.colors.textMuted,
                                    title: "New Enrollments",
                                    isOn: $newEnrollments,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                                
                                Divider()
                                    .padding(.leading, 60)
                                    .background(themeManager.colors.borderColor)
                                
                                // Course Approvals
                                NotificationToggleRow(
                                    icon: "checkmark.seal.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.accentPurple : themeManager.colors.textMuted,
                                    title: "Course Approvals",
                                    isOn: $courseApprovals,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                                
                                Divider()
                                    .padding(.leading, 60)
                                    .background(themeManager.colors.borderColor)
                                
                                // User Activity
                                NotificationToggleRow(
                                    icon: "chart.line.uptrend.xyaxis",
                                    iconColor: notificationsEnabled ? themeManager.colors.statusWarning : themeManager.colors.textMuted,
                                    title: "User Activity",
                                    isOn: $userActivity,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                            }
                            .background(themeManager.colors.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
                            )
                            .padding(.horizontal)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        
                        // System Notifications Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("System Notifications")
                                .font(.system(.headline, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .padding(.horizontal)
                            
                            VStack(spacing: 0) {
                                // System Alerts
                                NotificationToggleRow(
                                    icon: "exclamationmark.triangle.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.statusDanger : themeManager.colors.textMuted,
                                    title: "System Alerts",
                                    isOn: $systemAlerts,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                                
                                Divider()
                                    .padding(.leading, 60)
                                    .background(themeManager.colors.borderColor)
                                
                                // Weekly Reports
                                NotificationToggleRow(
                                    icon: "chart.bar.doc.horizontal.fill",
                                    iconColor: notificationsEnabled ? themeManager.colors.accentBlue : themeManager.colors.textMuted,
                                    title: "Weekly Reports",
                                    isOn: $weeklyReports,
                                    isEnabled: notificationsEnabled
                                )
                                .environmentObject(themeManager)
                            }
                            .background(themeManager.colors.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
                            )
                            .padding(.horizontal)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 24)
                .animation(.easeInOut, value: notificationsEnabled)
            }
            
            // Toast Message Overlay
            if showToast {
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "bell.slash.fill")
                            .foregroundColor(.white)
                        Text(toastMessage)
                            .font(.system(.body, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(Color.black.opacity(0.8))
                    .cornerRadius(12)
                    .padding(.bottom, 50)
                }
                .transition(.move(edge: .bottom))
                .animation(.easeInOut, value: showToast)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .alert("Push Notifications Disabled", isPresented: $showSystemPermissionAlert) {
            Button("Cancel", role: .cancel) {
                // Revert push notifications toggle if user cancels
                pushNotifications = false
            }
            Button("Open Settings") {
                // Open iOS Settings app to notification settings
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                // Also revert the toggle since permissions need to be enabled first
                pushNotifications = false
            }
        } message: {
            Text("Push notifications are disabled in iOS Settings. Please enable permissions to receive alerts.")
        }
    }
    
    // MARK: - Helper Methods
    
    /// Handle master switch change - disable/enable all notification toggles
    private func handleMasterSwitchChange(_ isEnabled: Bool) {
        if !isEnabled {
            // When master switch is turned OFF, show toast message
            toastMessage = "Notifications have been turned off"
            showToast = true
            
            // Hide toast after 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                showToast = false
            }
        }
    }
    
    /// Check iOS system-level notification permissions
    private func checkSystemNotificationPermissions() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                // Only show alert if permissions are explicitly denied
                if settings.authorizationStatus == .denied {
                    // Show alert to guide user to Settings
                    showSystemPermissionAlert = true
                } else if settings.authorizationStatus == .notDetermined {
                    // Request permission if not yet determined
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
                        DispatchQueue.main.async {
                            if !granted {
                                // User denied the permission request
                                pushNotifications = false
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Notification Toggle Row with Enable/Disable Support
struct NotificationToggleRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let icon: String
    let iconColor: Color
    let title: String
    @Binding var isOn: Bool
    var isEnabled: Bool = true // Controls whether the toggle is interactive
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(iconColor)
                .frame(width: 28, height: 28)
            Text(title)
                .font(.system(.body, design: .rounded))
                .foregroundColor(isEnabled ? themeManager.colors.textPrimary : themeManager.colors.textMuted)
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(themeManager.colors.statusSuccess)
                .disabled(!isEnabled) // Disable toggle when master switch is off
        }
        .padding(16)
    }
}
