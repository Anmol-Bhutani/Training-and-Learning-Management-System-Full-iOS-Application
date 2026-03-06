

import SwiftUI

struct CourseCurriculumView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let courseId: UUID
    let courseTitle: String
    let currentProgress: Int
    let instructorName: String
    
    @StateObject private var viewModel = CourseCurriculumViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var navigateToLesson = false
    @State private var selectedLesson: LessonModel?
    @State private var expandedModuleIds: Set<UUID> = []
    @State private var pendingLessonNavigation: LessonModel? = nil
    @State private var locallyCompletedLessonIds: Set<UUID> = [] // Track completed lessons for instant UI update

    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // MARK: - HEADER
                headerSection

                if viewModel.isLoading {
                    Spacer()
                    ProgressView().tint(themeManager.colors.accentBlue)
                    Spacer()
                } else if let error = viewModel.errorMessage {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("😕").font(.system(size: 40))
                        Text(error).foregroundColor(themeManager.colors.textSecondary).multilineTextAlignment(.center).padding()
                        Button("Retry") {
                            Task { await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress) }
                        }.foregroundColor(themeManager.colors.accentBlue)
                    }
                    Spacer()
                } else if viewModel.modules.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("📚").font(.system(size: 40))
                        Text("No modules found for this course.").foregroundColor(themeManager.colors.textSecondary)
                    }
                    Spacer()
                } else {
                    // MARK: - CONTENT
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            ForEach(viewModel.modules) { module in
                                moduleSection(module: module)
                            }
                        }
                        .padding()
                        .padding(.bottom, 100)
                    }
                }
            }

            // MARK: - BOTTOM BUTTON
            VStack {
                Spacer()
                
                Button {
                    // Find first incomplete lesson based on progress
                    let allLessons = viewModel.modules.flatMap { $0.lessons }
                    guard !allLessons.isEmpty else { return }
                    
                    let completedCount = Int(Double(allLessons.count) * (Double(viewModel.currentProgress) / 100.0))
                    
                    // Get the next lesson to learn (the first incomplete one)
                    if completedCount < allLessons.count {
                        selectedLesson = allLessons[completedCount]
                    } else {
                        // If all complete, go to first lesson
                        selectedLesson = allLessons.first
                    }
                    navigateToLesson = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                        Text("Resume Learning")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(28)
                    .shadow(color: themeManager.colors.accentBlue.opacity(0.3), radius: 10, y: 5)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
                .disabled(viewModel.modules.isEmpty)
                .opacity(viewModel.modules.isEmpty ? 0.5 : 1.0)
            }
        }
        .navigationBarHidden(true)
        .task {
            // Use the passed in progress initially
            await viewModel.fetchCurriculum(courseId: courseId, progress: currentProgress)
        }
        .navigationDestination(isPresented: $navigateToLesson) {
            if let lesson = selectedLesson {
                // Find the index of this lesson in the flat list of all lessons
                let allLessons = viewModel.modules.flatMap { $0.lessons }
                let lessonIndex = allLessons.firstIndex(where: { $0.id == lesson.id }) ?? 0
                
                // Find which module this lesson belongs to to get its status
                let parentModule = viewModel.modules.first(where: { m in m.lessons.contains(where: { $0.id == lesson.id }) })
                let isCompleted = parentModule != nil ? (getLessonStatus(module: parentModule!, lessonIndex: parentModule!.lessons.firstIndex(where: { $0.id == lesson.id }) ?? 0) == .completed) : false

                // Route to appropriate viewer based on lesson type
                switch lesson.type {
                case .quiz:
                    if let quizId = lesson.quizId {
                        QuizView(
                            quizId: quizId,
                            courseTitle: courseTitle,
                            lessonIndex: lessonIndex,
                            totalLessons: allLessons.count,
                            onCompletion: {
                                // Instant UI update
                                locallyCompletedLessonIds.insert(lesson.id)
                                Task {
                                    let success = await viewModel.updateProgress(
                                        courseId: courseId,
                                        lessonIndex: lessonIndex,
                                        totalLessons: allLessons.count
                                    )
                                    if success {
                                        await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress)
                                    }
                                }
                            },
                            onNavigateToNext: {
                                if lessonIndex < allLessons.count - 1 {
                                    pendingLessonNavigation = allLessons[lessonIndex + 1]
                                    navigateToLesson = false
                                }
                            },
                            onNavigateToPrevious: {
                                if lessonIndex > 0 {
                                    pendingLessonNavigation = allLessons[lessonIndex - 1]
                                    navigateToLesson = false
                                }
                            }
                        )
                    } else {
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.largeTitle)
                                .foregroundColor(themeManager.colors.statusWarning)
                            Text("Quiz not properly linked")
                                .foregroundColor(themeManager.colors.textPrimary)
                            Text("This lesson doesn't have a valid quiz ID.")
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(themeManager.colors.background)
                    }
                case .video:
                    VideoLessonView(
                        courseId: courseId,
                        courseTitle: courseTitle,
                        lesson: lesson,
                        instructorName: instructorName,
                        lessonIndex: lessonIndex,
                        totalLessons: allLessons.count,
                        isAlreadyCompleted: isCompleted,
                        onMarkAsCompleted: { index, total in
                            // Instant UI update
                            locallyCompletedLessonIds.insert(lesson.id)
                            Task {
                                let success = await viewModel.updateProgress(
                                    courseId: courseId,
                                    lessonIndex: index,
                                    totalLessons: total
                                )
                                if success {
                                    await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress)
                                }
                            }
                        },
                        onNavigateToNext: {
                            if lessonIndex < allLessons.count - 1 {
                                pendingLessonNavigation = allLessons[lessonIndex + 1]
                                navigateToLesson = false
                            }
                        },
                        onNavigateToPrevious: {
                            if lessonIndex > 0 {
                                pendingLessonNavigation = allLessons[lessonIndex - 1]
                                navigateToLesson = false
                            }
                        }
                    )
                case .pdf:
                    PDFLessonView(
                        courseId: courseId,
                        courseTitle: courseTitle,
                        lesson: lesson,
                        instructorName: instructorName,
                        lessonIndex: lessonIndex,
                        totalLessons: allLessons.count,
                        isAlreadyCompleted: isCompleted,
                        onMarkAsCompleted: { index, total in
                            // Instant UI update
                            locallyCompletedLessonIds.insert(lesson.id)
                            Task {
                                let success = await viewModel.updateProgress(
                                    courseId: courseId,
                                    lessonIndex: index,
                                    totalLessons: total
                                )
                                if success {
                                    await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress)
                                }
                            }
                        },
                        onNavigateToNext: {
                            if lessonIndex < allLessons.count - 1 {
                                pendingLessonNavigation = allLessons[lessonIndex + 1]
                                navigateToLesson = false
                            }
                        },
                        onNavigateToPrevious: {
                            if lessonIndex > 0 {
                                pendingLessonNavigation = allLessons[lessonIndex - 1]
                                navigateToLesson = false
                            }
                        }
                    )
                case .ppt:
                    PPTLessonView(
                        courseId: courseId,
                        courseTitle: courseTitle,
                        lesson: lesson,
                        instructorName: instructorName,
                        lessonIndex: lessonIndex,
                        totalLessons: allLessons.count,
                        isAlreadyCompleted: isCompleted,
                        onMarkAsCompleted: { index, total in
                            // Instant UI update
                            locallyCompletedLessonIds.insert(lesson.id)
                            Task {
                                let success = await viewModel.updateProgress(
                                    courseId: courseId,
                                    lessonIndex: index,
                                    totalLessons: total
                                )
                                if success {
                                    await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress)
                                }
                            }
                        },
                        onNavigateToNext: {
                            if lessonIndex < allLessons.count - 1 {
                                pendingLessonNavigation = allLessons[lessonIndex + 1]
                                navigateToLesson = false
                            }
                        },
                        onNavigateToPrevious: {
                            if lessonIndex > 0 {
                                pendingLessonNavigation = allLessons[lessonIndex - 1]
                                navigateToLesson = false
                            }
                        }
                    )
                case .text:
                    TextLessonView(
                        courseId: courseId,
                        courseTitle: courseTitle,
                        lesson: lesson,
                        instructorName: instructorName,
                        lessonIndex: lessonIndex,
                        totalLessons: allLessons.count,
                        isAlreadyCompleted: isCompleted,
                        onMarkAsCompleted: { index, total in
                            // Instant UI update
                            locallyCompletedLessonIds.insert(lesson.id)
                            Task {
                                let success = await viewModel.updateProgress(
                                    courseId: courseId,
                                    lessonIndex: index,
                                    totalLessons: total
                                )
                                if success {
                                    await viewModel.fetchCurriculum(courseId: courseId, progress: viewModel.currentProgress)
                                }
                            }
                        },
                        onNavigateToNext: {
                            if lessonIndex < allLessons.count - 1 {
                                pendingLessonNavigation = allLessons[lessonIndex + 1]
                                navigateToLesson = false
                            }
                        },
                        onNavigateToPrevious: {
                            if lessonIndex > 0 {
                                pendingLessonNavigation = allLessons[lessonIndex - 1]
                                navigateToLesson = false
                            }
                        }
                    )
                }

            }
        }
        .onChange(of: navigateToLesson) { isNavigating in
            // When navigation dismisses, check if we have a pending lesson to navigate to
            if !isNavigating, let pendingLesson = pendingLessonNavigation {
                pendingLessonNavigation = nil
                // Small delay to allow the dismiss animation to complete
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    selectedLesson = pendingLesson
                    navigateToLesson = true
                }
            }
        }
    }

    // MARK: - COMPONENTS
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .padding(8)
                        .background(Circle().fill(themeManager.colors.cardBackground))
                }

                Text(courseTitle)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1)

                Spacer()
            }

            // Progress Card
            VStack(spacing: 12) {
                HStack {
                    Text("\(viewModel.currentProgress)% Complete")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(themeManager.colors.accentBlue)

                    Spacer()

                    Text("\(viewModel.modules.count) Modules")
                        .font(.system(size: 12))
                        .foregroundColor(themeManager.colors.textSecondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(themeManager.colors.textPrimary.opacity(0.1))
                            .frame(height: 8)

                        Capsule()
                            .fill(themeManager.colors.accentBlue)
                            .frame(width: geo.size.width * CGFloat(viewModel.currentProgress) / 100.0, height: 8)
                    }
                }
                .frame(height: 8)
            }
            .padding()
            .background(themeManager.colors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            )
        }
        .padding()
    }

    private func moduleSection(module: CourseCurriculumViewModel.ModuleWithLessons) -> some View {
        let isExpanded = expandedModuleIds.contains(module.id)
        
        return VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    if isExpanded {
                        expandedModuleIds.remove(module.id)
                    } else {
                        expandedModuleIds.insert(module.id)
                    }
                }
            } label: {
                HStack {
                    // Determine if module is completed, active, or locked
                    let status = getModuleStatus(module: module)
                    
                    iconCircle(system: status.icon, color: status.color(for: themeManager))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("MODULE \(module.orderIndex + 1)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(status.color(for: themeManager))

                        Text(module.title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(status == .locked ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    Image(systemName: "chevron.down")
                        .foregroundColor(themeManager.colors.textMuted)
                        .font(.system(size: 12))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding()
                .background(themeManager.colors.cardBackground)
            }
            .buttonStyle(PlainButtonStyle())
            
            if isExpanded && !module.lessons.isEmpty {
                VStack(spacing: 12) {
                    ForEach(Array(module.lessons.enumerated()), id: \.offset) { index, lesson in
                        let lessonStatus = getLessonStatus(module: module, lessonIndex: index)
                        
                        Button {
                            if lessonStatus != .locked {
                                selectedLesson = lesson
                                navigateToLesson = true
                            }
                        } label: {
                            lessonItemView(lesson: lesson, status: lessonStatus)
                        }
                    }
                }
                .padding(.vertical, 16)
                .background(themeManager.colors.backgroundAlt)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
        .onAppear {
            // Auto-expand active module
            if getModuleStatus(module: module) == .active && expandedModuleIds.isEmpty {
                expandedModuleIds.insert(module.id)
            }
        }
    }

    private func lessonItemView(lesson: LessonModel, status: ProgressStatus) -> some View {
        HStack(spacing: 12) {
            // Use specialized icons for content types
            Image(systemName: status == .locked ? "lock.fill" : (status == .completed ? "checkmark.circle.fill" : lesson.type.icon))
                .foregroundColor(status.color(for: themeManager))
                .font(.system(size: 16))
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title)
                    .font(.system(size: 14))
                    .foregroundColor(status == .locked ? themeManager.colors.textMuted : (status == .completed ? themeManager.colors.textSecondary : themeManager.colors.textPrimary))
                
                if let duration = lesson.duration, !duration.isEmpty {
                    HStack(spacing: 4) {
                        Text(duration)
                    }
                    .font(.system(size: 10))
                    .foregroundColor(themeManager.colors.textMuted)
                }
            }

            Spacer()
            
            if status == .active {
                Text(lesson.type.rawValue.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(4)
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal)
        .opacity(status == .locked ? 0.5 : 1.0)
    }

    private func iconCircle(system: String, color: Color) -> some View {
        Circle()
            .fill(color.opacity(0.15))
            .frame(width: 36, height: 36)
            .overlay(
                Image(systemName: system)
                    .foregroundColor(color)
                    .font(.system(size: 14, weight: .bold))
            )
    }
    
    // MARK: - PROGRESS LOGIC
    
    enum ProgressStatus {
        case completed, active, locked
        
        var icon: String {
            switch self {
            case .completed: return "checkmark.circle.fill"
            case .active: return "play.circle.fill"
            case .locked: return "lock.fill"
            }
        }
        
        func color(for themeManager: ThemeManager) -> Color {
            switch self {
            case .completed: return themeManager.colors.statusSuccess
            case .active: return themeManager.colors.accentBlue
            case .locked: return themeManager.colors.textMuted
            }
        }
    }
    
    private func getModuleStatus(module: CourseCurriculumViewModel.ModuleWithLessons) -> ProgressStatus {
        let allLessons = viewModel.modules.flatMap { $0.lessons }
        let totalCount = allLessons.count
        if totalCount == 0 { return .active }
        
        // Use rounding to match getLessonStatus logic
        let completedCount = Int(round(Double(totalCount) * (Double(viewModel.currentProgress) / 100.0)))
        
        // Find index of first lesson in this module in the flat list
        guard let firstLessonIndex = allLessons.firstIndex(where: { lesson in
            module.lessons.contains(where: { $0.id == lesson.id })
        }) else { return .locked }
        
        let lastLessonIndex = firstLessonIndex + module.lessons.count - 1
        
        if completedCount > lastLessonIndex {
            return .completed
        } else if completedCount >= firstLessonIndex {
            return .active
        } else {
            return .locked
        }
    }
    
    private func getLessonStatus(module: CourseCurriculumViewModel.ModuleWithLessons, lessonIndex: Int) -> ProgressStatus {
        // If course is 100% complete, all lessons should show as completed
        if viewModel.currentProgress >= 100 {
            return .completed
        }
        
        let allLessons = viewModel.modules.flatMap { $0.lessons }
        let totalCount = allLessons.count
        if totalCount == 0 { return .active }
        
        // Get the lesson at this index
        guard lessonIndex < module.lessons.count else { return .locked }
        let lesson = module.lessons[lessonIndex]
        
        // Check if this lesson was locally marked as completed (instant UI feedback)
        if locallyCompletedLessonIds.contains(lesson.id) {
            return .completed
        }
        
        // Get flat index of this lesson
        guard let moduleFirstLessonIndexFlat = allLessons.firstIndex(where: { l in
            module.lessons.contains(where: { $0.id == l.id })
        }) else { return .locked }
        
        let lessonFlatIndex = moduleFirstLessonIndexFlat + lessonIndex
        
        // Check if the previous lesson was locally completed - if so, this lesson should be active (unlocked)
        if lessonFlatIndex > 0 {
            let previousLesson = allLessons[lessonFlatIndex - 1]
            if locallyCompletedLessonIds.contains(previousLesson.id) {
                return .active
            }
        }
        
        // Use rounding instead of truncation to properly calculate completed lessons
        let completedCount = Int(round(Double(totalCount) * (Double(viewModel.currentProgress) / 100.0)))
        
        if lessonFlatIndex < completedCount {
            return .completed
        } else if lessonFlatIndex == completedCount {
            return .active
        } else {
            return .locked
        }
    }
}

#Preview {
    CourseCurriculumView(courseId: UUID(), courseTitle: "Advanced SwiftUI Design", currentProgress: 75, instructorName: "Sarah Jenkins")
}
