import SwiftUI
import Combine


struct AdminCoursesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var navigationState: AdminNavigationState
    @StateObject private var viewModel = AdminCoursesViewModel()
    // Remove local selectedTab
    
    var filteredCourses: [AdminCourseModel] {
        switch navigationState.selectedCourseFilter {
        case 0: return viewModel.courses.filter { $0.status == "active" }
        case 1: return viewModel.courses.filter { $0.status == "pending" }
        case 2: return viewModel.courses.filter { $0.status == "unsuspend_requested" }
        case 3: return viewModel.courses.filter { $0.status == "archived" || $0.status == "rejected" || $0.status == "suspended" }
        default: return viewModel.courses
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Segmented Control
                    Picker("Status", selection: $navigationState.selectedCourseFilter) {
                        Text("Live").tag(0)
                        Text("Pending").tag(1)
                        Text("Unsuspend").tag(2)
                        Text("Others").tag(3)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    .background(Color.clear)
                    
                    if viewModel.isLoading {
                        VStack {
                            Spacer()
                            ProgressView("Loading courses...")
                                .tint(themeManager.colors.accentBlue)
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                        }
                    } else if filteredCourses.isEmpty {
                        EmptyStateView(
                            icon: "book.closed.fill",
                            title: "No Courses",
                            message: "There are no \(navigationState.selectedCourseFilter == 0 ? "live" : navigationState.selectedCourseFilter == 1 ? "pending" : navigationState.selectedCourseFilter == 2 ? "unsuspend request" : "archived/other") courses to display at the moment."
                        )
                        .environmentObject(themeManager)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(filteredCourses) { course in
                                    CourseRow(
                                        course: course,
                                        color: colorForStatus(course.status),
                                        showApprovalControls: navigationState.selectedCourseFilter == 1 || navigationState.selectedCourseFilter == 2,
                                        onView: {
                                            navigationState.selectedCourse = course
                                        },
                                        onApprove: {
                                            viewModel.approveCourseLocal(course)
                                            Task {
                                                _ = await viewModel.approveCourse(id: course.id)
                                            }
                                        },
                                        onReject: {
                                            viewModel.rejectCourseLocal(course)
                                            Task {
                                                _ = await viewModel.rejectCourse(id: course.id)
                                            }
                                        },
                                        onArchive: {
                                            if navigationState.selectedCourseFilter == 0 {
                                                // Live tab -> Archive it
                                                viewModel.archiveCourseLocal(course)
                                                Task { _ = await viewModel.archiveCourse(id: course.id) }
                                            } else if navigationState.selectedCourseFilter == 3 {
                                                if course.status == "suspended" {
                                                    // Suspended -> Archive it
                                                    viewModel.archiveCourseLocal(course)
                                                    Task { _ = await viewModel.archiveCourse(id: course.id) }
                                                } else {
                                                    // Archived or Rejected -> Make Live
                                                    viewModel.approveCourseLocal(course)
                                                    Task { _ = await viewModel.approveCourse(id: course.id) }
                                                }
                                            } else if navigationState.selectedCourseFilter == 2 {
                                                // Unsuspend tab -> Reject/Archive?
                                                viewModel.archiveCourseLocal(course)
                                                Task { _ = await viewModel.archiveCourse(id: course.id) }
                                            }
                                        },
                                        onSuspend: {
                                            if navigationState.selectedCourseFilter == 0 {
                                                // Live tab -> Suspend it
                                                viewModel.suspendCourseLocal(course)
                                                Task { _ = await viewModel.suspendCourse(id: course.id) }
                                            } else if navigationState.selectedCourseFilter == 3 {
                                                if course.status == "suspended" {
                                                    // Suspended -> Unsuspend (Make Live)
                                                    viewModel.approveCourseLocal(course)
                                                    Task { _ = await viewModel.approveCourse(id: course.id) }
                                                } else {
                                                    // Archived or Rejected -> Suspend it
                                                    viewModel.suspendCourseLocal(course)
                                                    Task { _ = await viewModel.suspendCourse(id: course.id) }
                                                }
                                            }
                                        },
                                        archiveLabel: getArchiveLabel(course, filter: navigationState.selectedCourseFilter),
                                        archiveIcon: getArchiveIcon(course, filter: navigationState.selectedCourseFilter),
                                        archiveColor: getArchiveColor(course, filter: navigationState.selectedCourseFilter),
                                        suspendLabel: getSuspendLabel(course, filter: navigationState.selectedCourseFilter),
                                        suspendIcon: getSuspendIcon(course, filter: navigationState.selectedCourseFilter),
                                        suspendColor: getSuspendColor(course, filter: navigationState.selectedCourseFilter),
                                        approveLabel: navigationState.selectedCourseFilter == 2 ? "Unsuspend" : "Approve"
                                    )
                                    .environmentObject(themeManager)
                                    .onTapGesture {
                                        navigationState.selectedCourse = course
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                        }
                        
                        /*
                        // Hidden Navigation Link Removed - Using navigationDestination below
                        */
                    }
                }
                .background(Color.clear)
            }
            .navigationTitle("Courses")
            .toolbar(.visible, for: .tabBar)
            .navigationDestination(isPresented: Binding(
                get: { navigationState.selectedCourse != nil },
                set: { if !$0 { navigationState.selectedCourse = nil } }
            )) {
                if let course = navigationState.selectedCourse {
                    AdminCourseDetailView(viewModel: viewModel, course: course)
                        .environmentObject(themeManager)
                }
            }
            .onAppear {
                print("📚 AdminCoursesView: Courses screen appeared")
                Task {
                    await viewModel.fetchCourses()
                }
            }
        }
    }
    
    func colorForStatus(_ status: String) -> Color {
        switch status.lowercased() {
        case "active", "published": return themeManager.colors.statusSuccess
        case "pending", "pending review", "unsuspend_requested": return themeManager.colors.statusWarning
        case "draft": return themeManager.colors.accentBlue
        case "suspended": return themeManager.colors.statusDanger
        case "archived", "rejected": return themeManager.colors.textMuted
        default: return themeManager.colors.accentBlue
        }
    }
    
    // MARK: - Dynamic Label Helpers
    
    func getArchiveLabel(_ course: AdminCourseModel, filter: Int) -> String {
        if filter == 3 {
            return (course.status == "archived" || course.status == "rejected") ? "Make Live" : "Archive"
        }
        return "Archive"
    }
    
    func getArchiveIcon(_ course: AdminCourseModel, filter: Int) -> String {
        if filter == 3 && (course.status == "archived" || course.status == "rejected") {
            return "checkmark.circle"
        }
        return "archivebox"
    }
    
    func getArchiveColor(_ course: AdminCourseModel, filter: Int) -> Color {
        if filter == 3 && (course.status == "archived" || course.status == "rejected") {
            return themeManager.colors.statusSuccess
        }
        return themeManager.colors.textSecondary
    }
    
    func getSuspendLabel(_ course: AdminCourseModel, filter: Int) -> String {
        if filter == 3 && course.status == "suspended" {
            return "Unsuspend"
        }
        return "Suspend"
    }
    
    func getSuspendIcon(_ course: AdminCourseModel, filter: Int) -> String {
        if filter == 2 && course.status == "suspended" {
            return "play.circle"
        }
        return "pause.circle"
    }
    
    func getSuspendColor(_ course: AdminCourseModel, filter: Int) -> Color {
        if filter == 2 && course.status == "suspended" {
            return themeManager.colors.statusSuccess // Or blue
        }
        return themeManager.colors.statusWarning
    }
}
