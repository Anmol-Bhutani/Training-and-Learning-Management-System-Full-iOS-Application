import SwiftUI


struct AdminDashboardView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var navigationState: AdminNavigationState
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = AdminDashboardViewModel()
    
    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Good Morning,")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                Text(authService.currentUserFullName.isEmpty ? "Admin" : authService.currentUserFullName)
                                    .font(.system(.title2, design: .rounded).weight(.bold))
                                    .foregroundColor(themeManager.colors.textPrimary)
                            }
                            
                            Spacer()
                            
                            // Notification Icon
                            NavigationLink(destination: AdminNotificationsView().environmentObject(themeManager)) {
                                ZStack(alignment: .topTrailing) {
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(themeManager.colors.textPrimary)
                                        .padding(8)
                                        .background(themeManager.colors.cardBackground)
                                        .clipShape(Circle())
                                        .overlay(
                                            Circle()
                                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                        )
                                    
                                    if viewModel.unreadNotificationsCount > 0 {
                                        Circle()
                                            .fill(themeManager.colors.statusDanger)
                                            .frame(width: 10, height: 10)
                                            .offset(x: 0, y: 0)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Stats Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                            StatCard(title: "Total Users", value: "\(viewModel.totalUsers)", icon: "person.2", color: themeManager.colors.accentBlue)
                                .environmentObject(themeManager)
                            StatCard(title: "Active Courses", value: "\(viewModel.activeCourses)", icon: "book", color: themeManager.colors.statusSuccess)
                                .environmentObject(themeManager)
                            StatCard(title: "Total Courses", value: "\(viewModel.totalCourses)", icon: "book.closed", color: themeManager.colors.accentPurple)
                                .environmentObject(themeManager)
                            StatCard(title: "Pending Requests", value: "\(viewModel.pendingRequestsCount)", icon: "clock.badge.exclamationmark", color: themeManager.colors.statusWarning)
                                .environmentObject(themeManager)
                        }
                        .padding(.horizontal)
                        
                        // Analytics Section
                        VStack(alignment: .leading, spacing: 16) {
                            NavigationLink(destination: AdminAnalyticsView().environmentObject(themeManager)) {
                                ActionItem(title: "Analytics Overview", subtitle: "View system insights and reports", icon: "chart.xyaxis.line", color: themeManager.colors.accentPurple)
                                    .environmentObject(themeManager)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal)

                        // Attention Section  
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Attention Needed")
                                .font(.system(.headline, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .padding(.horizontal)
                            
                            // Only show if there are pending courses
                            if viewModel.pendingApprovals > 0 {
                                Button(action: {
                                    navigationState.navigateToPendingCourses()
                                }) {
                                    ActionItem(title: "New Course Approval", subtitle: "\(viewModel.pendingApprovals) Pending review", icon: "exclamationmark.triangle.fill", color: themeManager.colors.statusWarning)
                                        .environmentObject(themeManager)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            
                            NavigationLink(destination: EnrollmentManagementView().environmentObject(themeManager)) {
                                ActionItem(title: "Enrollment Request", subtitle: "Awaiting approval", icon: "person.crop.circle.badge.questionmark", color: themeManager.colors.accentBlue)
                                    .environmentObject(themeManager)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        
                        Spacer()
                    }
                    .padding(.top)
                }
                .background(Color.clear)
            }
            .navigationTitle("Dashboard")
            .navigationBarHidden(true)
            .toolbar(.visible, for: .tabBar)
            .onAppear {
                print("📊 AdminDashboardView: Dashboard appeared, fetching stats")
                
                // Request permission at dashboard level too, just in case
                LocalNotificationManager.shared.requestPermission()
                
                Task {
                    await viewModel.fetchDashboardStats()
                    viewModel.subscribeToRealtimeNotifications()
                }
            }
            .onDisappear {
                
            }
        }
    }
}
