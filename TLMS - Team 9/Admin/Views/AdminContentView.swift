import SwiftUI


struct AdminContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var navigationState = AdminNavigationState()
    
    var body: some View {
        TabView(selection: $navigationState.selectedTab) {
            AdminDashboardView()
                .environmentObject(themeManager)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)
            
            AdminUsersView()
                .environmentObject(themeManager)
                .tabItem {
                    Label("Users", systemImage: "person.2.fill")
                }
                .tag(1)
            
            AdminCoursesView()
                .environmentObject(themeManager)
                .tabItem {
                    Label("Courses", systemImage: "book.fill")
                }
                .tag(2)
            
            AdminProfileView()
                .environmentObject(themeManager)
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
                .tag(3)
        }
        .environmentObject(navigationState)
        .accentColor(themeManager.colors.accentBlue)
        .onAppear {
            print("✅ AdminContentView: Admin interface loaded with theme: \(themeManager.currentTheme)")
        }
    }
}
