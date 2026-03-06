import SwiftUI

struct AdminNotificationsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = AdminNotificationsViewModel()
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            if notificationsEnabled {
                // Show notifications list when enabled
                if viewModel.isLoading {
                    ProgressView()
                        .tint(themeManager.colors.textPrimary)
                } else if viewModel.todayNotifications.isEmpty && viewModel.earlierNotifications.isEmpty {
                     // Empty State
                     VStack(spacing: 16) {
                         Image(systemName: "bell.slash")
                             .font(.system(size: 50))
                             .foregroundColor(themeManager.colors.textSecondary)
                         Text("No new notifications")
                             .font(.headline)
                             .foregroundColor(themeManager.colors.textSecondary)
                     }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            if !viewModel.todayNotifications.isEmpty {
                                sectionHeader("Today")
                                
                                ForEach(viewModel.todayNotifications) { notification in
                                    NavigationLink(destination: getDestination(for: notification)) {
                                        AdminNotificationCard(notification: notification) {
                                            viewModel.markAsRead(notification)
                                        }
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .padding(.horizontal)
                                }
                            }
                            
                            if !viewModel.earlierNotifications.isEmpty {
                                sectionHeader("Earlier")
                                
                                ForEach(viewModel.earlierNotifications) { notification in
                                    NavigationLink(destination: getDestination(for: notification)) {
                                        AdminNotificationCard(notification: notification) {
                                            viewModel.markAsRead(notification)
                                        }
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        viewModel.loadNotifications()
                    }
                }
            } else {
                // Show "No notifications yet" when disabled
                VStack(spacing: 16) {
                    Image(systemName: "bell.slash.fill")
                        .font(.system(size: 60))
                        .foregroundColor(themeManager.colors.textMuted)
                    
                    Text("Notifications Disabled")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text("Notifications are currently turned off. Enable them in settings to receive updates.")
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(themeManager.colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    // Optional: Link to settings if available
                }
            }
        }
        .navigationTitle("Notifications")
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if notificationsEnabled {
                Button("Mark all read") {
                    viewModel.markAllAsRead()
                }
                .font(.caption)
                .foregroundColor(themeManager.colors.accentBlue)
                .disabled(viewModel.todayNotifications.isEmpty && viewModel.earlierNotifications.isEmpty)
            }
        }
        .onAppear {
            print("🔔 AdminNotificationsView: Screen appeared")
            // Request permission for system notifications
            LocalNotificationManager.shared.requestPermission()
            
            if notificationsEnabled {
                viewModel.loadNotifications()
                viewModel.subscribeToRealtime()
            }
        }
        .onDisappear {
            viewModel.unsubscribeFromRealtime()
        }
    }
    
    @ViewBuilder
    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textSecondary)
                .padding(.horizontal)
            Spacer()
        }
    }
    
    @ViewBuilder
    private func getDestination(for notification: AdminNotificationModel) -> some View {
        switch notification.type {
        case .enrollment:
            EnrollmentManagementView().environmentObject(themeManager)
        case .courseApproval:
            CourseApprovalView().environmentObject(themeManager)
        default:
            // Fallback
            VStack {
                Text(notification.title)
                    .font(.headline)
                Text(notification.message)
                    .padding()
            }
            .environmentObject(themeManager)
        }
    }
}
