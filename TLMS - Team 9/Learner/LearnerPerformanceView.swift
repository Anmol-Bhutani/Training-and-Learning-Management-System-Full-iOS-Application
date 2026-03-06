
import SwiftUI
import Supabase

struct LearnerPerformanceView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let profile: LearnerProfileData // Data already fetched by ProfileViewModel
    
    // State for review sheet
    @State private var showReviewSheet = false
    @State private var selectedCourseForReview: LearnerCourseProgress?
    @State private var reviewRating: Int = 0
    @State private var reviewText: String = ""
    @State private var isSubmittingReview = false
    @State private var showReviewSuccess = false
    @State private var reviewError: String?
    
    // State for certificate view
    @State private var showCertificate = false
    @State private var selectedCourseForCertificate: LearnerCourseProgress?
    
    var body: some View {
        ZStack {
            themeManager.colors.dashboardBackground
                .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 20) {
                    // Overall Stats Card
                    overallStatsCard
                    
                    // Course Progress Card
                    courseProgressCard
                    
                    // Quiz Performance Card
                    quizPerformanceCard
                    
                    // Recent Courses Section
                    recentCoursesCard
                    
                    // Recent Quizzes Section
                    recentQuizzesCard
                    
                    // Learning Insights
                    insightsCard
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
        }
        .navigationTitle("Performance")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showReviewSheet) {
            reviewSheet
        }
        .sheet(item: $selectedCourseForCertificate) { course in
            CertificateView(
                courseTitle: course.title,
                courseId: course.courseId,
                instructorName: "Instructor",
                completionDate: course.lastAccessed ?? Date()
            )
            .environmentObject(themeManager)
        }
    }
}

// MARK: - Overall Stats Card
private extension LearnerPerformanceView {
    var overallStatsCard: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("OVERALL PROGRESS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
            }
            
            // Progress Ring and Stats
            HStack(spacing: 20) {
                // Progress Ring
                ZStack {
                    Circle()
                        .stroke(themeManager.colors.textMuted.opacity(0.2), lineWidth: 12)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(profile.progress.overallCompletion) / 100)
                        .stroke(
                            LinearGradient(
                                colors: [themeManager.colors.accentBlue, themeManager.colors.accentPurple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text("\(profile.progress.overallCompletion)")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(themeManager.colors.textPrimary)
                        Text("%")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .frame(width: 100, height: 100)
                
                // Stats Grid
                VStack(alignment: .leading, spacing: 12) {
                    statRow(icon: "book.fill", label: "Courses", value: "\(profile.stats.coursesEnrolled)", color: themeManager.colors.accentBlue)
                    statRow(icon: "clock.fill", label: "Hours", value: "\(profile.stats.hoursSpent)h", color: themeManager.colors.accentPurple)
                    statRow(icon: "checkmark.seal.fill", label: "Completed", value: "\(profile.stats.certificationsAchieved)", color: themeManager.colors.statusSuccess)
                }
                
                Spacer()
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
    
    func statRow(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 24, height: 24)
                .background(color.opacity(0.15))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(themeManager.colors.textSecondary)
                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(themeManager.colors.textPrimary)
            }
        }
    }
}

// MARK: - Course Progress Card
private extension LearnerPerformanceView {
    var courseProgressCard: some View {
        VStack(spacing: 16) {
            HStack {
                Text("COURSE PROGRESS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
                Text("\(profile.stats.coursesEnrolled) Total")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(themeManager.colors.textMuted)
            }
            
            VStack(spacing: 10) {
                progressBar(title: "Completed", value: profile.stats.certificationsAchieved, total: max(profile.stats.coursesEnrolled, 1), color: themeManager.colors.statusSuccess)
                progressBar(title: "In Progress", value: profile.stats.coursesEnrolled - profile.stats.certificationsAchieved, total: max(profile.stats.coursesEnrolled, 1), color: themeManager.colors.accentBlue)
            }
            
            HStack {
                Text("Completion Rate")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(themeManager.colors.textPrimary)
                Spacer()
                Text("\(profile.progress.overallCompletion)%")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(themeManager.colors.accentBlue)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
    
    func progressBar(title: String, value: Int, total: Int, color: Color) -> some View {
        VStack(spacing: 6) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(color).frame(width: 6, height: 6)
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                Spacer()
                Text("\(value)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(themeManager.colors.textMuted.opacity(0.15))
                    Capsule()
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(value) / CGFloat(total))
                }
            }
            .frame(height: 5)
        }
    }
}

// MARK: - Quiz Performance Card
private extension LearnerPerformanceView {
    var quizPerformanceCard: some View {
        VStack(spacing: 16) {
            HStack {
                Text("QUIZ PERFORMANCE")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
                Text("\(profile.recentQuizzes.count) Quizzes")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(themeManager.colors.textMuted)
            }
            
            // Score Overview
            HStack {
                VStack(spacing: 4) {
                    Text("\(profile.progress.averageQuizScore)%")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(themeManager.colors.accentBlue)
                    Text("Average")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                
                VStack(spacing: 4) {
                    Text(gradeFor(score: profile.progress.averageQuizScore))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(gradeColor(for: profile.progress.averageQuizScore))
                    Text("Grade")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
            }
            
            Divider().background(themeManager.colors.borderColor)
            
            // Pass/Fail
            let passed = profile.recentQuizzes.filter { $0.score >= 70 }.count
            let failed = profile.recentQuizzes.count - passed
            
            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Circle().fill(themeManager.colors.statusSuccess).frame(width: 8, height: 8)
                    Text("Passed: \(passed)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                HStack(spacing: 6) {
                    Circle().fill(themeManager.colors.statusDanger).frame(width: 8, height: 8)
                    Text("Failed: \(failed)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                Spacer()
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
    
    func gradeFor(score: Int) -> String {
        switch score {
        case 90...100: return "A"
        case 80..<90: return "B"
        case 70..<80: return "C"
        case 60..<70: return "D"
        default: return "F"
        }
    }
    
    func gradeColor(for score: Int) -> Color {
        switch score {
        case 90...100: return themeManager.colors.statusSuccess
        case 80..<90: return themeManager.colors.accentBlue
        case 70..<80: return themeManager.colors.statusWarning
        default: return themeManager.colors.statusDanger
        }
    }
}

// MARK: - Recent Quizzes Card
private extension LearnerPerformanceView {
    var recentQuizzesCard: some View {
        VStack(spacing: 16) {
            HStack {
                Text("RECENT QUIZZES")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
            }
            
            if profile.recentQuizzes.isEmpty {
                Text("No quizzes taken yet")
                    .font(.system(size: 13))
                    .foregroundColor(themeManager.colors.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else {
                ForEach(profile.recentQuizzes.prefix(5)) { quiz in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(quiz.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .lineLimit(1)
                            Text(quiz.date)
                                .font(.system(size: 11))
                                .foregroundColor(themeManager.colors.textMuted)
                        }
                        Spacer()
                        Text("\(quiz.score)%")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(quiz.score >= 70 ? themeManager.colors.statusSuccess : themeManager.colors.statusDanger)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
}

// MARK: - Insights Card
private extension LearnerPerformanceView {
    var insightsCard: some View {
        let insights = generateInsights()
        
        return VStack(spacing: 16) {
            HStack {
                Text("LEARNING INSIGHTS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
            }
            
            ForEach(insights, id: \.title) { insight in
                insightRow(icon: insight.icon, title: insight.title, description: insight.description, color: insight.color)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
    
    func insightRow(icon: String, title: String, description: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(themeManager.colors.textPrimary)
                Text(description)
                    .font(.system(size: 12))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineLimit(2)
            }
            
            Spacer(minLength: 0)
        }
    }
    
    struct Insight {
        let icon: String
        let title: String
        let description: String
        let color: Color
    }
    
    func generateInsights() -> [Insight] {
        var insights: [Insight] = []
        
        // Course completion insight
        if profile.stats.certificationsAchieved > 0 {
            insights.append(Insight(
                icon: "checkmark.seal.fill",
                title: "Courses Completed",
                description: "You've completed \(profile.stats.certificationsAchieved) course\(profile.stats.certificationsAchieved > 1 ? "s" : "")! Great progress!",
                color: themeManager.colors.statusSuccess
            ))
        }
        
        // Quiz performance insight
        if profile.progress.averageQuizScore >= 80 {
            insights.append(Insight(
                icon: "star.fill",
                title: "Excellent Quiz Performance",
                description: "Your \(profile.progress.averageQuizScore)% average is outstanding. Keep it up!",
                color: themeManager.colors.statusSuccess
            ))
        } else if profile.progress.averageQuizScore >= 60 {
            insights.append(Insight(
                icon: "chart.line.uptrend.xyaxis",
                title: "Good Progress",
                description: "Your \(profile.progress.averageQuizScore)% average shows solid understanding. Keep practicing!",
                color: themeManager.colors.accentBlue
            ))
        } else if !profile.recentQuizzes.isEmpty {
            insights.append(Insight(
                icon: "lightbulb.fill",
                title: "Room to Grow",
                description: "Review course material before quizzes to boost your scores.",
                color: themeManager.colors.statusWarning
            ))
        }
        
        // Learning hours insight
        if profile.stats.hoursSpent > 0 {
            insights.append(Insight(
                icon: "clock.fill",
                title: "Learning Time",
                description: "You've spent \(profile.stats.hoursSpent) hours learning. Great dedication!",
                color: themeManager.colors.accentPurple
            ))
        }
        
        // Encourage if no progress
        if insights.isEmpty {
            insights.append(Insight(
                icon: "sparkles",
                title: "Start Your Journey",
                description: "Enroll in courses and take quizzes to track your progress!",
                color: themeManager.colors.accentBlue
            ))
        }
        
        return insights
    }
}

// MARK: - Recent Courses Card
private extension LearnerPerformanceView {
    var recentCoursesCard: some View {
        VStack(spacing: 16) {
            HStack {
                Text("RECENT COURSES")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                Spacer()
                Text("\(profile.recentCourses.count) Total")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(themeManager.colors.textMuted)
            }
            
            if profile.recentCourses.isEmpty {
                Text("No courses enrolled")
                    .font(.system(size: 13))
                    .foregroundColor(themeManager.colors.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else {
                ForEach(profile.recentCourses.prefix(5)) { course in
                    courseRow(course: course)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.cardBackground))
    }
    
    func courseRow(course: LearnerCourseProgress) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // Thumbnail
                AsyncImage(url: URL(string: course.thumbnailUrl ?? "")) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        RoundedRectangle(cornerRadius: 8)
                            .fill(themeManager.colors.inputBackground)
                            .overlay(Image(systemName: "book.fill").foregroundColor(themeManager.colors.textMuted).font(.system(size: 14)))
                    }
                }
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(course.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(1)
                    
                    // Progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(themeManager.colors.textMuted.opacity(0.15))
                            Capsule()
                                .fill(course.isCompleted ? themeManager.colors.statusSuccess : themeManager.colors.accentBlue)
                                .frame(width: geo.size.width * CGFloat(course.progress) / 100)
                        }
                    }
                    .frame(height: 4)
                }
                
                Text("\(course.progressPercentage)%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(course.isCompleted ? themeManager.colors.statusSuccess : themeManager.colors.accentBlue)
            }
            
            // Action buttons for completed courses
            if course.isCompleted {
                HStack(spacing: 12) {
                    Button(action: {
                        selectedCourseForReview = course
                        reviewRating = 0
                        reviewText = ""
                        showReviewSheet = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                            Text("Review")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(themeManager.colors.statusWarning)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(themeManager.colors.statusWarning.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    
                    Button(action: {
                        selectedCourseForCertificate = course
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "doc.text.fill")
                                .font(.system(size: 12))
                            Text("View Certificate")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(themeManager.colors.accentBlue.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    
                    Spacer()
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Review Sheet
private extension LearnerPerformanceView {
    var reviewSheet: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.dashboardBackground
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Course Title
                    VStack(spacing: 8) {
                        Text("Review Course")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(themeManager.colors.textPrimary)
                        Text(selectedCourseForReview?.title ?? "Course")
                            .font(.system(size: 14))
                            .foregroundColor(themeManager.colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Star Rating
                    VStack(spacing: 12) {
                        Text("Your Rating")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(themeManager.colors.textSecondary)
                        
                        HStack(spacing: 12) {
                            ForEach(1...5, id: \.self) { star in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        reviewRating = star
                                    }
                                }) {
                                    Image(systemName: star <= reviewRating ? "star.fill" : "star")
                                        .font(.system(size: 36))
                                        .foregroundColor(star <= reviewRating ? .yellow : themeManager.colors.textMuted)
                                        .scaleEffect(star <= reviewRating ? 1.1 : 1.0)
                                }
                                .disabled(isSubmittingReview)
                            }
                        }
                    }
                    .padding(.vertical, 16)
                    
                    // Review Text
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Write Your Review (Optional)")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(themeManager.colors.textSecondary)
                        
                        TextEditor(text: $reviewText)
                            .frame(height: 120)
                            .padding(12)
                            .scrollContentBackground(.hidden)
                            .background(themeManager.colors.inputBackground)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
                            )
                            .foregroundColor(themeManager.colors.textPrimary)
                            .disabled(isSubmittingReview)
                    }
                    
                    // Error message
                    if let error = reviewError {
                        Text(error)
                            .font(.system(size: 13))
                            .foregroundColor(themeManager.colors.statusDanger)
                            .padding(.top, 4)
                    }
                    
                    // Success message
                    if showReviewSuccess {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Review saved successfully!")
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(themeManager.colors.statusSuccess)
                        .padding(.top, 4)
                    }
                    
                    Spacer()
                    
                    // Submit Button
                    Button(action: {
                        submitReview()
                    }) {
                        HStack(spacing: 8) {
                            if isSubmittingReview {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.8)
                            }
                            Text(isSubmittingReview ? "Submitting..." : "Submit Review")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(reviewRating > 0 && !isSubmittingReview ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                        )
                    }
                    .disabled(reviewRating == 0 || isSubmittingReview)
                }
                .padding(24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        showReviewSheet = false
                    }
                    .foregroundColor(themeManager.colors.accentBlue)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    
    // MARK: - Submit Review to Supabase
    func submitReview() {
        guard let course = selectedCourseForReview else { return }
        
        isSubmittingReview = true
        reviewError = nil
        showReviewSuccess = false
        
        Task {
            do {
                let session = try await SupabaseService.shared.client.auth.session
                let userID = session.user.id
                
                // Create review data
                struct CourseReview: Encodable {
                    let user_id: UUID
                    let course_id: UUID
                    let rating: Int
                    let review_text: String?
                }
                
                let review = CourseReview(
                    user_id: userID,
                    course_id: course.courseId,
                    rating: reviewRating,
                    review_text: reviewText.isEmpty ? nil : reviewText
                )
                
                // Upsert review into Supabase with conflict resolution
                try await SupabaseService.shared.client
                    .from("course_reviews")
                    .upsert(review, onConflict: "user_id,course_id")
                    .execute()
                
                await MainActor.run {
                    isSubmittingReview = false
                    showReviewSuccess = true
                    
                    // Close sheet after delay
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        showReviewSheet = false
                    }
                }
                
                print("✅ Review submitted successfully for course: \(course.title)")
                
                // Notify other views to refresh their review stats
                NotificationCenter.default.post(name: Notification.Name("ReviewSubmitted"), object: nil)
                
            } catch {
                print("❌ Review submission failed: \(error.localizedDescription)")
                await MainActor.run {
                    isSubmittingReview = false
                    reviewError = "Failed to submit review: \(error.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Helper Functions
private extension LearnerPerformanceView {
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        LearnerPerformanceView(
            profile: LearnerProfileData(
                user: LearnerUser(id: UUID(), name: "Test User", email: "test@example.com", department: "Engineering", avatarUrl: ""),
                progress: LearnerProgress(overallCompletion: 68, aheadCourses: 3, averageQuizScore: 82),
                stats: LearnerProfileStats(coursesEnrolled: 5, hoursSpent: 12, certificationsAchieved: 2),
                recentQuizzes: [
                    LearnerQuizResult(id: UUID(), quizId: UUID(), title: "Swift Basics", date: "Jan 20", score: 85, correct: 17, incorrect: 3, totalQuestions: 20),
                    LearnerQuizResult(id: UUID(), quizId: UUID(), title: "iOS Fundamentals", date: "Jan 18", score: 78, correct: 16, incorrect: 4, totalQuestions: 20)
                ],
                recentCourses: [
                    LearnerCourseProgress(id: UUID(), courseId: UUID(), title: "Swift Programming", progress: 100, thumbnailUrl: nil, isCompleted: true, lastAccessed: Date()),
                    LearnerCourseProgress(id: UUID(), courseId: UUID(), title: "iOS Development", progress: 75, thumbnailUrl: nil, isCompleted: false, lastAccessed: Date())
                ],
                preferences: LearnerPreferences(),
                appInfo: LearnerAppInfo(version: "1.0", build: "1")
            )
        )
        .environmentObject(ThemeManager.shared)
    }
}

