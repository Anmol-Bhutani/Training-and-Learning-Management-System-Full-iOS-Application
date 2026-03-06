import SwiftUI
import Supabase
import Combine


struct AdminCourseDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: AdminCoursesViewModel
    let course: AdminCourseModel
    @Environment(\.presentationMode) var presentationMode
    
    @State private var expandedModules: Set<UUID> = []
    @State private var selectedLesson: LessonModel? = nil
    @State private var showLessonContent = false
    
    @State private var showApprovalAlert = false
    @State private var showRejectionAlert = false
    @State private var showSuspendAlert = false
    @State private var showArchiveAlert = false
    @State private var alertMessage = ""
    @State private var showAlert = false
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // 1. Overview Section
                    overviewSection
                    
                    // 2. Curriculum Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Course Curriculum")
                                .font(.system(.title3, design: .rounded).bold())
                                .foregroundColor(themeManager.colors.textPrimary)
                            
                            Spacer()
                            
                            if !viewModel.modules.isEmpty {
                                Text("\(viewModel.modules.count) Modules")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(themeManager.colors.textPrimary.opacity(0.05))
                                    .cornerRadius(6)
                            }
                        }
                        .padding(.horizontal)
                        
                        curriculumSection
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 120)
            }
            
            // Bottom Action Bar (Floating)
            bottomActionBar
        }
        .navigationTitle("Course Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            print("📖 AdminCourseDetailView: Opening course \(course.id)")
            Task {
                await viewModel.fetchCurriculum(courseId: course.id)
            }
        }
        // Alerts remain the same...
        .alert("Approve Course", isPresented: $showApprovalAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Approve", role: .none) {
                viewModel.approveCourseLocal(course)
                Task { _ = await viewModel.approveCourse(id: course.id) }
                dismissWithAlert("Course approved and published.")
            }
        } message: { Text("Approve '\(course.title)' and make it live for learners?") }
        .alert("Reject Course", isPresented: $showRejectionAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reject", role: .destructive) {
                viewModel.rejectCourseLocal(course)
                Task { _ = await viewModel.rejectCourse(id: course.id) }
                dismissWithAlert("Course rejected.")
            }
        } message: { Text("Reject '\(course.title)'? The instructor will be notified.") }
        .alert("Suspend Course", isPresented: $showSuspendAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Suspend", role: .destructive) {
                viewModel.suspendCourseLocal(course)
                Task { _ = await viewModel.suspendCourse(id: course.id) }
                dismissWithAlert("Course suspended.")
            }
        } message: { Text("Suspend '\(course.title)'? Learners will no longer have access.") }
        .alert("Archive Course", isPresented: $showArchiveAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Archive", role: .destructive) {
                viewModel.archiveCourseLocal(course)
                Task { _ = await viewModel.archiveCourse(id: course.id) }
                dismissWithAlert("Course archived.")
            }
        } message: { Text("Archive '\(course.title)'? It will be removed from the live list.") }
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Confirmed"), message: Text(alertMessage), dismissButton: .default(Text("OK")) {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .sheet(isPresented: $showLessonContent) {
            if let lesson = selectedLesson {
                AdminLessonContentView(lesson: lesson)
                    .environmentObject(themeManager)
            }
        }
    }
    
    // MARK: - Overview Section
    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Hero Card
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(colorForStatus(course.status).opacity(0.12))
                            .frame(width: 60, height: 60)
                        Image(systemName: "graduationcap.fill")
                            .font(.title2)
                            .foregroundColor(colorForStatus(course.status))
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(displayStatus)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(colorForStatus(course.status))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(colorForStatus(course.status).opacity(0.1))
                            .cornerRadius(6)
                        
                        Text(course.instructorName)
                            .font(.headline)
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                    Spacer()
                }
                
                Text(course.title)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                if let description = course.description {
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .lineSpacing(4)
                }
            }
            .padding(20)
            .background(themeManager.colors.cardBackground)
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(themeManager.colors.borderColor, lineWidth: 1))
            .padding(.horizontal)
            
            // Metadata Stats
            HStack(spacing: 12) {
                StatPill(icon: "tag.fill", text: course.category)
                StatPill(icon: "chart.bar.fill", text: course.level)
                StatPill(icon: "calendar", text: String(course.createdAt.prefix(10)))
            }
            .padding(.horizontal)
        }
    }
    
    private var displayStatus: String {
        let status = course.status.lowercased()
        if status == "unsuspend_requested" {
            return "AWAITING UNSUSPEND"
        }
        return status.uppercased()
    }
    
    // MARK: - Curriculum Section
    private var curriculumSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if viewModel.isLoadingCurriculum {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(themeManager.colors.accentBlue)
                        .padding()
                    Spacer()
                }
            } else if viewModel.modules.isEmpty {
                EmptyStateView(
                    icon: "tray.fill",
                    title: "No Content Found",
                    message: "The educator hasn't uploaded any modules or lessons for this course yet."
                )
            } else {
                ForEach(viewModel.modules) { module in
                    ModuleAccordion(
                        module: module,
                        lessons: viewModel.lessonsByModule[module.id] ?? [],
                        isExpanded: expandedModules.contains(module.id)
                    ) {
                        if expandedModules.contains(module.id) {
                            expandedModules.remove(module.id)
                        } else {
                            expandedModules.insert(module.id)
                        }
                    } onLessonTap: { lesson in
                        selectedLesson = lesson
                        showLessonContent = true
                    }
                    .environmentObject(themeManager)
                }
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Bottom Action Bar
    private var bottomActionBar: some View {
        VStack {
            Spacer()
            HStack(spacing: 12) {
                if course.status == "pending" {
                    Button(action: { showApprovalAlert = true }) {
                        ActionButtonLabel(title: "Approve", icon: "checkmark.circle.fill", color: themeManager.colors.statusSuccess)
                    }
                    Button(action: { showRejectionAlert = true }) {
                        ActionButtonLabel(title: "Reject", icon: "xmark.circle.fill", color: themeManager.colors.statusDanger)
                    }
                } else if course.status == "active" {
                    Button(action: { showSuspendAlert = true }) {
                        ActionButtonLabel(title: "Suspend", icon: "pause.circle.fill", color: themeManager.colors.statusWarning)
                    }
                    Button(action: { showArchiveAlert = true }) {
                        ActionButtonLabel(title: "Archive", icon: "archivebox.fill", color: themeManager.colors.textSecondary)
                    }
                } else if course.status == "unsuspend_requested" {
                    Button(action: { showApprovalAlert = true }) {
                        ActionButtonLabel(title: "Unsuspend", icon: "play.circle.fill", color: themeManager.colors.statusSuccess)
                    }
                    Button(action: { showArchiveAlert = true }) {
                        ActionButtonLabel(title: "Archive", icon: "archivebox.fill", color: themeManager.colors.textSecondary)
                    }
                } else {
                    Button(action: { showApprovalAlert = true }) {
                        ActionButtonLabel(title: "Make Live", icon: "play.circle.fill", color: themeManager.colors.statusSuccess)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                themeManager.colors.cardBackground
                    .shadow(color: Color.black.opacity(0.3), radius: 20, y: -5)
            )
            .cornerRadius(24, corners: [.topLeft, .topRight])
        }
        .ignoresSafeArea(edges: .bottom)
    }
    
    private func dismissWithAlert(_ message: String) {
        alertMessage = message
        showAlert = true
    }
    
    func colorForStatus(_ status: String) -> Color {
        switch status.lowercased() {
        case "active", "published": return themeManager.colors.statusSuccess
        case "pending", "pending review", "unsuspend_requested": return themeManager.colors.statusWarning
        case "rejected": return themeManager.colors.statusDanger
        case "suspended": return themeManager.colors.statusDanger
        case "archived": return themeManager.colors.textMuted
        default: return themeManager.colors.accentBlue
        }
    }
}

// MARK: - Supporting Components

struct SegmentButton: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                    Text(title)
                }
                .font(.system(size: 15, weight: isSelected ? .bold : .medium, design: .rounded))
                .foregroundColor(isSelected ? themeManager.colors.accentBlue : themeManager.colors.textSecondary)
                
                Rectangle()
                    .fill(isSelected ? themeManager.colors.accentBlue : Color.clear)
                    .frame(height: 3)
                    .cornerRadius(1.5)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct StatPill: View {
    @EnvironmentObject var themeManager: ThemeManager
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.system(size: 12, weight: .medium, design: .rounded))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(themeManager.colors.cardBackground)
        .foregroundColor(themeManager.colors.textSecondary)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
}

struct ModuleAccordion: View {
    @EnvironmentObject var themeManager: ThemeManager
    let module: ModuleModel
    let lessons: [LessonModel]
    let isExpanded: Bool
    let toggle: () -> Void
    let onLessonTap: (LessonModel) -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Button(action: toggle) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MODULE \(module.number)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(themeManager.colors.accentBlue)
                        Text(module.title)
                            .font(.system(.headline, design: .rounded))
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(themeManager.colors.textMuted)
                }
                .padding()
                .background(themeManager.colors.cardBackground)
            }
            
            if isExpanded {
                VStack(spacing: 0) {
                    ForEach(lessons) { lesson in
                        Button(action: {
                            onLessonTap(lesson)
                        }) {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(themeManager.colors.background)
                                        .frame(width: 32, height: 32)
                                    Image(systemName: lesson.type.icon)
                                        .font(.system(size: 14))
                                        .foregroundColor(themeManager.colors.accentBlue)
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                        .font(.system(size: 14, weight: .medium, design: .rounded))
                                        .foregroundColor(themeManager.colors.textPrimary)
                                    Text(lesson.duration ?? "Resource")
                                        .font(.system(size: 12))
                                        .foregroundColor(themeManager.colors.textMuted)
                                }
                                Spacer()
                                
                                Image(systemName: "play.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(themeManager.colors.accentBlue.opacity(0.6))
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 20)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        if lesson.id != lessons.last?.id {
                            Divider()
                                .padding(.leading, 68)
                                .opacity(0.1)
                        }
                    }
                }
                .background(themeManager.colors.cardBackground.opacity(0.5))
            }
        }
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
}

struct ActionButtonLabel: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(.subheadline, design: .rounded).bold())
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(color)
        .foregroundColor(.white)
        .cornerRadius(14)
    }
}
