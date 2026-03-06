
import SwiftUI

struct SessionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var router = RoleRouter.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @StateObject private var guidanceVM = AssistantOverlayViewModel()
    @StateObject private var locationService = LocationService.shared
    @State private var showSiri = false
    @State private var showLocationPermissionFlow = false
    @State private var hasCheckedLocationPrompt = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if router.isAuthenticated {
                    if let role = router.role {
                        switch role {
                        case .admin:
                            AdminRootView()
                        case .educator:
                            EducatorRootView()
                        case .learner:
                            LearnerRootView()
                        }
                    } else {
                        // Authenticated but role not yet loaded
                        ZStack {
                            themeManager.colors.background.ignoresSafeArea()
                            ProgressView("Loading your dashboard…")
                                .tint(themeManager.colors.textPrimary)
                                .foregroundStyle(themeManager.colors.textPrimary)
                        }
                    }
                } else if !hasCompletedOnboarding {
                    OnboardingView()
                } else {
                    // Completed onboarding but not authenticated - show login
                    LoginView()
                        .environmentObject(themeManager)
                }
            }
            .animation(.easeInOut, value: router.isAuthenticated)
            .animation(.easeInOut, value: router.role)
            
            if router.isAuthenticated && router.role == .learner {
                AssistantFloatingButton { 
                    withAnimation(.spring()) {
                        showSiri = true 
                    }
                }
                .transition(.scale.combined(with: .opacity))
            }
            
            if showSiri && router.role == .learner {
                AssistantOverlayView(viewModel: guidanceVM, isPresented: $showSiri)
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .sheet(isPresented: $showLocationPermissionFlow) {
            LocationPermissionFlow {
                print("📍 Location permission flow completed")
            }
            .environmentObject(themeManager)
        }
        .onChange(of: router.isAuthenticated) { isAuthenticated in
            if isAuthenticated {
                checkAndShowLocationPrompt()
            }
        }
        .onChange(of: router.role) { _ in
            if router.isAuthenticated && !hasCheckedLocationPrompt {
                checkAndShowLocationPrompt()
            }
        }
        .onChange(of: router.isAuthenticated) { isAuthenticated in
            if isAuthenticated {
                checkAndShowLocationPrompt()
            }
        }
        .onChange(of: router.role) { _ in
            if router.isAuthenticated && !hasCheckedLocationPrompt {
                checkAndShowLocationPrompt()
            }
        }
    }
    
    // MARK: - Location Permission Check
    
    private func checkAndShowLocationPrompt() {
        guard let role = router.role else { return }
        guard !hasCheckedLocationPrompt else { return }
        
        // Only show for learners and educators, not admins
        guard role == .learner || role == .educator else {
            hasCheckedLocationPrompt = true
            return
        }
        
        hasCheckedLocationPrompt = true
        
        Task {
            let hasBeenPrompted = await locationService.checkIfUserHasBeenPrompted()
            
            if !hasBeenPrompted {
                // Small delay for better UX
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
                
                await MainActor.run {
                    showLocationPermissionFlow = true
                }
            }
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        if router.isAuthenticated {
            if let role = router.role {
                switch role {
                case .admin: AdminRootView()
                case .educator: EducatorRootView()
                case .learner: LearnerRootView()
                }
            } else {
                loadingOverlay
            }
        } else if !hasCompletedOnboarding {
            OnboardingView()
        } else {
            LoginView()
        }
    }

    private var loadingOverlay: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            ProgressView("Loading your dashboard…")
                .tint(themeManager.colors.textPrimary)
                .foregroundStyle(themeManager.colors.textPrimary)
        }
    }
}

// MARK: - ROOT VIEWS

private struct AdminRootView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var navManager = AssistantNavigationManager.shared
    
    var body: some View {
        AdminContentView()
            .environmentObject(themeManager)
    }
}


private struct EducatorRootView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var navManager = AssistantNavigationManager.shared
    
    var body: some View {
        TabView(selection: $navManager.educatorTab) {
            NavigationStack {
                EducatorDashboardView()
            }
            .tabItem {
                Label("Dashboard", systemImage: "house.fill")
            }
            .tag(0)
            
            NavigationStack {
                EducatorCoursesView()
            }
            .tabItem {
                Label("Courses", systemImage: "book.fill")
            }
            .tag(1)
            
            NavigationStack {
                CommunityRootView()
            }
            .tabItem {
                Label("Community", systemImage: "person.3.fill")
            }
            .tag(2)

            NavigationStack {
                EducatorProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
            .tag(3)
        }
        .onAppear {
            print("📚 EducatorRootView: Educator view appeared")
        }
    }
}


private struct LearnerRootView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var navManager = AssistantNavigationManager.shared
    
    var body: some View {
        TabView(selection: $navManager.learnerTab) {
            LearnerDashboard()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(0)

            NavigationStack {
                NewCoursesView()
                    .navigationDestination(isPresented: Binding(
                        get: { navManager.selectedCourse != nil },
                        set: { if !$0 { navManager.selectedCourse = nil } }
                    )) {
                        if let course = navManager.selectedCourse {
                            CourseDetailView(course: course)
                        }
                    }
            }
            .tabItem {
                Label("New Courses", systemImage: "sparkles")
            }
            .tag(1)

            NavigationStack {
                MyCoursesView()
            }
            .tabItem {
                Label("My Courses", systemImage: "book.fill")
            }
            .tag(2)

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
            .tag(3)
        }
        .accentColor(themeManager.colors.accentBlue)
        .onAppear {
            print("👨‍🎓 LearnerRootView: Learner view appeared")
        }
    }
}
