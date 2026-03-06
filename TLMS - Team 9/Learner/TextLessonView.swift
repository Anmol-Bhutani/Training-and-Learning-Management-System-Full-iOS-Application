
import SwiftUI

struct TextLessonView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let courseId: UUID
    let courseTitle: String
    let lesson: LessonModel
    let instructorName: String
    let lessonIndex: Int
    let totalLessons: Int
    let isAlreadyCompleted: Bool
    
    var onMarkAsCompleted: ((Int, Int) -> Void)? = nil
    var onNavigateToNext: (() -> Void)? = nil
    var onNavigateToPrevious: (() -> Void)? = nil
    
    @Environment(\.dismiss) private var dismiss
    @State private var textContent: String = ""
    @State private var isCompleted: Bool = false
    @State private var showCompletedAlert: Bool = false
    @State private var isMarkingComplete: Bool = false
    @State private var isLoading: Bool = true
    
    private var progress: CGFloat {
        guard totalLessons > 0 else { return 0 }
        return CGFloat(lessonIndex + 1) / CGFloat(totalLessons)
    }
    
    var body: some View {
        ZStack {
            // Background
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Navigation
                topNavigation
                
                // Scroll Content
                if isLoading {
                    loadingView
                } else {
                    lessonContent
                }
                
                // Bottom CTA
                bottomCTA
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            isCompleted = isAlreadyCompleted
            loadTextContent()
        }
        .onDisappear {
            AssistantContentManager.shared.clearContent()
        }
        .alert("Lesson Completed", isPresented: $showCompletedAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    // MARK: - Top Navigation
    private var topNavigation: some View {
        VStack(spacing: 8) {
            HStack {
                // Back Button
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 36, height: 36)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(courseTitle)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(1)
                    
                    Text("LESSON \(lessonIndex + 1) OF \(totalLessons)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.colors.accentBlue)
                        .tracking(1)
                }
                
                Spacer()
            }
            .padding(.horizontal, 12)
            
            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(themeManager.colors.textPrimary.opacity(0.15))
                    Rectangle()
                        .fill(themeManager.colors.accentBlue)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 2)
        }
        .padding(.top, 10)
        .background(Color.black.opacity(0.4))
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(themeManager.colors.accentBlue)
            Text("Loading Content...")
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Lesson Content
    private var lessonContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                // Tags
                HStack(spacing: 10) {
                    Text("TEXT LESSON")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(themeManager.colors.accentBlue.opacity(0.2))
                        .foregroundColor(themeManager.colors.accentBlue)
                        .cornerRadius(20)
                    
                    if let duration = lesson.duration, !duration.isEmpty {
                        Text(duration.uppercased())
                            .font(.caption2)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                
                // Title
                Text(lesson.title)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                // Instructor
                HStack(spacing: 12) {
                    Circle()
                        .fill(themeManager.colors.textPrimary.opacity(0.1))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Text(instructorName.prefix(1))
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textPrimary)
                        )
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(instructorName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(themeManager.colors.textPrimary)
                        
                        Text("Instructor")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                
                // Lesson Info/Description
                if !lesson.info.isEmpty {
                    Text(lesson.info)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .lineSpacing(6)
                }
                
                // Main Content
                Text(textContent)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineSpacing(6)
                
                Spacer(minLength: 120)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
    }
    
    // MARK: - Bottom CTA
    private var bottomCTA: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LESSON PROGRESS")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    Text("\(lessonIndex + 1) of \(totalLessons) complete")
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                
                Spacer()
                
                ProgressView(value: progress)
                    .frame(width: 120)
                    .tint(themeManager.colors.accentBlue)
            }
            
            // Mark as Completed or Navigation
            if !isCompleted {
                Button {
                    markAsCompleted()
                } label: {
                    HStack {
                        if isMarkingComplete {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Mark as Completed")
                                .fontWeight(.bold)
                            Image(systemName: "checkmark.circle.fill")
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(30)
                }
                .disabled(isMarkingComplete)
            } else {
                // Lesson Navigation
                HStack(spacing: 12) {
                    Button {
                        onNavigateToPrevious?()
                    } label: {
                        HStack {
                            Image(systemName: "chevron.left")
                            Text("Previous")
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(lessonIndex == 0 ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(themeManager.colors.textPrimary.opacity(lessonIndex == 0 ? 0.05 : 0.1))
                        .cornerRadius(30)
                    }
                    .disabled(lessonIndex == 0)
                    .opacity(lessonIndex == 0 ? 0.5 : 1.0)
                    
                    Button {
                        onNavigateToNext?()
                    } label: {
                        HStack {
                            Text("Next Lesson")
                            Image(systemName: "chevron.right")
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(lessonIndex >= totalLessons - 1 ? themeManager.colors.textMuted : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(themeManager.colors.accentBlue.opacity(lessonIndex >= totalLessons - 1 ? 0.3 : 1.0))
                        .cornerRadius(30)
                    }
                    .disabled(lessonIndex >= totalLessons - 1)
                    .opacity(lessonIndex >= totalLessons - 1 ? 0.5 : 1.0)
                }
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [
                    themeManager.colors.background.opacity(0.9),
                    themeManager.colors.background.opacity(0.5),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
        )
    }
    
    // MARK: - Functions
    private func loadTextContent() {
        isLoading = true
        
        Task {
            // First, check if there's inline text content
            if let inlineContent = lesson.contentText, !inlineContent.isEmpty {
                print("✅ Using inline text content for lesson: \(lesson.title)")
                await MainActor.run {
                    self.textContent = inlineContent
                    self.isLoading = false
                }
                return
            }
            
            // Otherwise, try to fetch from URL
            if let contentURL = lesson.contentURL,
               let url = URL(string: contentURL) {
                print("🌐 Fetching text content from URL: \(contentURL)")
                do {
                    let (data, _) = try await URLSession.shared.data(from: url)
                    if let content = String(data: data, encoding: .utf8) {
                        await MainActor.run {
                            self.textContent = content
                            self.isLoading = false
                        }
                    } else {
                        await MainActor.run {
                            self.textContent = "Content not available."
                            self.isLoading = false
                        }
                    }
                } catch {
                    print("❌ Failed to load text content: \(error)")
                    await MainActor.run {
                        self.textContent = "Failed to load content."
                        self.isLoading = false
                    }
                }
            } else {
                // No content URL and no inline content
                print("⚠️ No content available for lesson: \(lesson.title)")
                await MainActor.run {
                    self.textContent = "No content available for this lesson."
                    self.isLoading = false
                }
            }
            
            // Register content for assistant after loading
            AssistantContentManager.shared.updateContent(
                title: "Lesson: \(lesson.title)",
                content: textContent.isEmpty ? lesson.info : textContent
            )
        }
    }
    
    private func markAsCompleted() {
        guard !isCompleted else { return }
        
        isMarkingComplete = true
        
        // Call the completion callback
        onMarkAsCompleted?(lessonIndex, totalLessons)
        
        // Update local state
        isCompleted = true
        isMarkingComplete = false
        showCompletedAlert = true
    }
}
