

import Foundation
import Supabase
import Combine

// MARK: - Performance Data Models

struct PerformanceData {
    let overallProgress: OverallProgressData
    let courseStats: CourseStatsData
    let quizPerformance: QuizPerformanceData
    let weeklyActivity: [WeeklyActivityItem]
    let recentCourses: [CourseProgressItem]
    let learningInsights: [LearningInsight]
}

struct OverallProgressData {
    let completionPercentage: Int
    let totalCoursesCompleted: Int
    let totalCoursesInProgress: Int
    let totalCoursesNotStarted: Int
    let streakDays: Int
    let totalLearningHours: Int
}

struct CourseStatsData {
    let totalEnrolled: Int
    let completed: Int
    let inProgress: Int
    let notStarted: Int
    let averageProgress: Double
}

struct QuizPerformanceData {
    let averageScore: Int
    let totalQuizzesTaken: Int
    let totalQuizzesPassed: Int
    let totalQuizzesFailed: Int
    let bestScore: Int
    let recentQuizzes: [QuizHistoryItem]
}

struct QuizHistoryItem: Identifiable {
    let id: UUID
    let title: String
    let score: Int
    let dateTaken: Date
    let passed: Bool
}

struct WeeklyActivityItem: Identifiable {
    let id = UUID()
    let day: String
    let hoursSpent: Double
    let lessonsCompleted: Int
}

struct CourseProgressItem: Identifiable {
    let id: UUID
    let title: String
    let progress: Double
    let thumbnailUrl: String?
    let lastAccessed: Date?
    let remainingTime: String?
}

struct LearningInsight: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let description: String
    let type: InsightType
    
    enum InsightType {
        case tip, achievement, goal, warning
    }
}

// MARK: - ViewModel

@MainActor
final class LearnerPerformanceViewModel: ObservableObject {
    
    @Published var performanceData: PerformanceData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    
    // MARK: - Fetch All Data
    
    func fetchPerformanceData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // Fetch all data concurrently
            async let enrollmentsTask = fetchEnrollments(for: userID)
            async let quizzesTask = fetchQuizResults(for: userID)
            async let activityTask = fetchWeeklyActivity(for: userID)
            async let streakTask = calculateStreak(for: userID)
            
            let (enrollments, quizzes, activity, streak) = await (
                enrollmentsTask,
                quizzesTask,
                activityTask,
                streakTask
            )
            
            // Process the data
            let overallProgress = calculateOverallProgress(
                enrollments: enrollments,
                streak: streak
            )
            
            let courseStats = calculateCourseStats(enrollments: enrollments)
            
            let quizPerformance = calculateQuizPerformance(quizzes: quizzes)
            
            let recentCourses = mapToRecentCourses(enrollments: enrollments)
            
            let insights = generateInsights(
                enrollments: enrollments,
                quizzes: quizzes,
                streak: streak
            )
            
            self.performanceData = PerformanceData(
                overallProgress: overallProgress,
                courseStats: courseStats,
                quizPerformance: quizPerformance,
                weeklyActivity: activity,
                recentCourses: recentCourses,
                learningInsights: insights
            )
            
            print("✅ PerformanceVM: All data loaded successfully")
            
        } catch {
            print("❌ PerformanceVM: Failed to fetch data")
            dump(error)
            errorMessage = "Failed to load performance data"
        }
        
        isLoading = false
    }
    
    // MARK: - Fetch Enrollments
    
    private func fetchEnrollments(for userID: UUID) async -> [PerformanceEnrollment] {
        struct EnrollmentWithCourse: Decodable {
            let id: UUID
            let course_id: UUID
            let progress: Double
            let last_accessed: Date?
            let enrolled_at: Date?
            let new_courses: CourseInfo?
            
            struct CourseInfo: Decodable {
                let title: String
                let thumbnail_url: String?
                let duration: String?
            }
        }
        
        do {
            // First try with !inner join and active filter (same as Dashboard)
            let data: [EnrollmentWithCourse] = try await client
                .from("course_enrollments")
                .select("""
                    id,
                    course_id,
                    progress,
                    last_accessed,
                    enrolled_at,
                    new_courses!inner(
                        title,
                        thumbnail_url,
                        duration
                    )
                """)
                .eq("user_id", value: userID)
                .eq("new_courses.status", value: "active")
                .order("last_accessed", ascending: false)
                .execute()
                .value
            
            print("✅ PerformanceVM: Fetched \(data.count) enrollments (active courses)")
            
            return data.map { enrollment in
                PerformanceEnrollment(
                    id: enrollment.id,
                    courseId: enrollment.course_id,
                    title: enrollment.new_courses?.title ?? "Unknown Course",
                    progress: enrollment.progress,
                    lastAccessed: enrollment.last_accessed,
                    enrolledAt: enrollment.enrolled_at,
                    duration: enrollment.new_courses?.duration,
                    thumbnailUrl: enrollment.new_courses?.thumbnail_url
                )
            }
        } catch {
            print("⚠️ PerformanceVM: Active enrollment fetch failed: \(error.localizedDescription)")
            
            // Fallback: Try without status filter
            do {
                let data: [EnrollmentWithCourse] = try await client
                    .from("course_enrollments")
                    .select("""
                        id,
                        course_id,
                        progress,
                        last_accessed,
                        enrolled_at,
                        new_courses(
                            title,
                            thumbnail_url,
                            duration
                        )
                    """)
                    .eq("user_id", value: userID)
                    .order("last_accessed", ascending: false)
                    .execute()
                    .value
                
                print("✅ PerformanceVM: Fetched \(data.count) enrollments (fallback)")
                
                return data.map { enrollment in
                    PerformanceEnrollment(
                        id: enrollment.id,
                        courseId: enrollment.course_id,
                        title: enrollment.new_courses?.title ?? "Unknown Course",
                        progress: enrollment.progress,
                        lastAccessed: enrollment.last_accessed,
                        enrolledAt: enrollment.enrolled_at,
                        duration: enrollment.new_courses?.duration,
                        thumbnailUrl: enrollment.new_courses?.thumbnail_url
                    )
                }
            } catch {
                print("⚠️ PerformanceVM: Fallback enrollment fetch also failed: \(error.localizedDescription)")
                return []
            }
        }
    }
    
    // MARK: - Fetch Quiz Results
    
    private func fetchQuizResults(for userID: UUID) async -> [PerformanceQuiz] {
        do {
            let results: [QuizResultResponse] = try await client
                .from("quiz_results")
                .select("*, quizzes:quiz_id(title)") // Re-added join
                .eq("learner_id", value: userID)
                .order("date_taken", ascending: false)
                .limit(20)
                .execute()
                .value
            
            print("✅ PerformanceVM: Fetched \(results.count) quiz results")
            
            return results.map { quiz in
                // `quiz.date_taken` is a Date? (timestamptz) — use it directly
                let date = quiz.date_taken ?? Date()

                return PerformanceQuiz(
                    id: quiz.id,
                    quizId: quiz.quiz_id ?? UUID(),
                    title: quiz.quiz_title ?? (quiz.quizzes?.title ?? "Untitled Quiz"),
                    score: quiz.score ?? 0,
                    correctAnswers: quiz.correct_answers ?? 0,
                    incorrectAnswers: quiz.incorrect_answers ?? 0,
                    totalQuestions: quiz.total_questions ?? 0,
                    dateTaken: date,
                    timeSpentSeconds: quiz.time_spent_seconds
                )
            }
        } catch {
            print("⚠️ PerformanceVM: Quiz fetch failed: \(error.localizedDescription)")
            return []
        }
    }
    
    // MARK: - Fetch Weekly Activity
    
    private func fetchWeeklyActivity(for userID: UUID) async -> [WeeklyActivityItem] {
        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"
        
        // Try fetching from lesson_completions first
        do {
            struct Completion: Decodable {
                let completed_at: Date
            }
            
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: today)!
            
            let completions: [Completion] = try await client
                .from("lesson_completions")
                .select("completed_at")
                .eq("user_id", value: userID)
                .gte("completed_at", value: weekAgo.ISO8601Format())
                .execute()
                .value
            
            if !completions.isEmpty {
                // Group by day
                var dayActivity: [String: Int] = [:]
                
                for completion in completions {
                    let dayKey = dayFormatter.string(from: completion.completed_at)
                    dayActivity[dayKey, default: 0] += 1
                }
                
                // Create weekly items
                var weeklyItems: [WeeklyActivityItem] = []
                
                for i in 0..<7 {
                    if let date = calendar.date(byAdding: .day, value: -(6-i), to: today) {
                        let dayKey = dayFormatter.string(from: date)
                        let lessons = dayActivity[dayKey] ?? 0
                        weeklyItems.append(WeeklyActivityItem(
                            day: dayKey,
                            hoursSpent: Double(lessons) * 0.5,
                            lessonsCompleted: lessons
                        ))
                    }
                }
                
                print("✅ PerformanceVM: Generated weekly activity from \(completions.count) completions")
                return weeklyItems
            }
        } catch {
            print("⚠️ PerformanceVM: lesson_completions table not available")
        }
        
        // Fallback: Use course_enrollments last_accessed to generate activity
        do {
            struct EnrollmentActivity: Decodable {
                let last_accessed: Date?
                let progress: Double
            }
            
            let enrollments: [EnrollmentActivity] = try await client
                .from("course_enrollments")
                .select("last_accessed, progress")
                .eq("user_id", value: userID)
                .execute()
                .value
            
            // Group by day based on last_accessed
            var dayActivity: [String: (count: Int, progress: Double)] = [:]
            
            for enrollment in enrollments {
                if let accessed = enrollment.last_accessed {
                    let dayKey = dayFormatter.string(from: accessed)
                    let current = dayActivity[dayKey] ?? (0, 0)
                    dayActivity[dayKey] = (current.count + 1, current.progress + enrollment.progress)
                }
            }
            
            // Create weekly items with estimated hours based on progress
            var weeklyItems: [WeeklyActivityItem] = []
            
            for i in 0..<7 {
                if let date = calendar.date(byAdding: .day, value: -(6-i), to: today) {
                    let dayKey = dayFormatter.string(from: date)
                    let activity = dayActivity[dayKey]
                    let lessons = activity?.count ?? 0
                    // Estimate hours: each 10% progress = ~30 min
                    let hoursFromProgress = (activity?.progress ?? 0) / 100.0 * 0.5
                    weeklyItems.append(WeeklyActivityItem(
                        day: dayKey,
                        hoursSpent: max(Double(lessons) * 0.3, hoursFromProgress),
                        lessonsCompleted: lessons
                    ))
                }
            }
            
            print("✅ PerformanceVM: Generated weekly activity from \(enrollments.count) enrollments")
            return weeklyItems
            
        } catch {
            print("⚠️ PerformanceVM: Enrollment activity fetch failed")
        }
        
        // Final fallback: Return empty activity (no sample data)
        return generateEmptyWeeklyActivity()
    }
    
    private func generateEmptyWeeklyActivity() -> [WeeklyActivityItem] {
        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"
        
        var weeklyItems: [WeeklyActivityItem] = []
        
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: -(6-i), to: today) {
                let dayKey = dayFormatter.string(from: date)
                // No sample data - show zeros when there's no real data
                weeklyItems.append(WeeklyActivityItem(
                    day: dayKey,
                    hoursSpent: 0,
                    lessonsCompleted: 0
                ))
            }
        }
        
        print("✅ PerformanceVM: No activity data found, showing empty chart")
        return weeklyItems
    }
    
    // MARK: - Calculate Streak
    
    private func calculateStreak(for userID: UUID) async -> Int {
        // Try user_activity table
        do {
            struct ActivityDate: Decodable {
                let activity_date: Date
            }
            
            let activities: [ActivityDate] = try await client
                .from("user_activity")
                .select("activity_date")
                .eq("user_id", value: userID)
                .order("activity_date", ascending: false)
                .limit(30)
                .execute()
                .value
            
            if !activities.isEmpty {
                return calculateConsecutiveDays(from: activities.map { $0.activity_date })
            }
        } catch {
            print("⚠️ user_activity not available")
        }
        
        // Fallback to lesson_completions
        do {
            struct CompletionDate: Decodable {
                let completed_at: Date
            }
            
            let completions: [CompletionDate] = try await client
                .from("lesson_completions")
                .select("completed_at")
                .eq("user_id", value: userID)
                .order("completed_at", ascending: false)
                .limit(30)
                .execute()
                .value
            
            if !completions.isEmpty {
                return calculateConsecutiveDays(from: completions.map { $0.completed_at })
            }
        } catch {
            print("⚠️ lesson_completions not available")
        }
        
        // Fallback to course_enrollments last_accessed
        do {
            struct EnrollmentDate: Decodable {
                let last_accessed: Date?
            }
            
            let enrollments: [EnrollmentDate] = try await client
                .from("course_enrollments")
                .select("last_accessed")
                .eq("user_id", value: userID)
                .order("last_accessed", ascending: false)
                .execute()
                .value
            
            let dates = enrollments.compactMap { $0.last_accessed }
            if !dates.isEmpty {
                return calculateConsecutiveDays(from: dates)
            }
        } catch {
            print("⚠️ Enrollment streak calculation failed")
        }
        
        return 0
    }
    
    private func calculateConsecutiveDays(from dates: [Date]) -> Int {
        guard !dates.isEmpty else { return 0 }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        let uniqueDates = Array(Set(dates.map { calendar.startOfDay(for: $0) })).sorted(by: >)
        
        guard let mostRecent = uniqueDates.first else { return 0 }
        
        if mostRecent < yesterday { return 0 }
        
        var streak = 0
        var checkDate = mostRecent
        
        for activityDate in uniqueDates {
            if calendar.isDate(activityDate, inSameDayAs: checkDate) {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if activityDate < checkDate {
                break
            }
        }
        
        return streak
    }
    
    // MARK: - Calculate Stats
    
    private func calculateOverallProgress(enrollments: [PerformanceEnrollment], streak: Int) -> OverallProgressData {
        let completed = enrollments.filter { $0.progress >= 100 }.count
        let inProgress = enrollments.filter { $0.progress > 0 && $0.progress < 100 }.count
        let notStarted = enrollments.filter { $0.progress == 0 }.count
        
        let totalProgress = enrollments.isEmpty ? 0 : Int(enrollments.reduce(0) { $0 + $1.progress } / Double(enrollments.count))
        
        // Calculate total hours
        var totalMinutes = 0
        for enrollment in enrollments {
            if let duration = enrollment.duration {
                let durationMinutes = parseDuration(duration)
                let progressRatio = enrollment.progress / 100.0
                totalMinutes += Int(Double(durationMinutes) * progressRatio)
            } else {
                // Estimate 5 hours per course
                totalMinutes += Int(enrollment.progress / 100.0 * 300)
            }
        }
        
        return OverallProgressData(
            completionPercentage: totalProgress,
            totalCoursesCompleted: completed,
            totalCoursesInProgress: inProgress,
            totalCoursesNotStarted: notStarted,
            streakDays: streak,
            totalLearningHours: totalMinutes / 60
        )
    }
    
    private func calculateCourseStats(enrollments: [PerformanceEnrollment]) -> CourseStatsData {
        let completed = enrollments.filter { $0.progress >= 100 }.count
        let inProgress = enrollments.filter { $0.progress > 0 && $0.progress < 100 }.count
        let notStarted = enrollments.filter { $0.progress == 0 }.count
        let avgProgress = enrollments.isEmpty ? 0 : enrollments.reduce(0) { $0 + $1.progress } / Double(enrollments.count)
        
        return CourseStatsData(
            totalEnrolled: enrollments.count,
            completed: completed,
            inProgress: inProgress,
            notStarted: notStarted,
            averageProgress: avgProgress
        )
    }
    
    private func calculateQuizPerformance(quizzes: [PerformanceQuiz]) -> QuizPerformanceData {
        let avgScore = quizzes.isEmpty ? 0 : quizzes.reduce(0) { $0 + $1.score } / quizzes.count
        let passed = quizzes.filter { $0.score >= 70 }.count
        let failed = quizzes.count - passed
        let bestScore = quizzes.map { $0.score }.max() ?? 0
        
        let recentQuizzes = quizzes.prefix(5).map { quiz in
            QuizHistoryItem(
                id: quiz.id,
                title: quiz.title,
                score: quiz.score,
                dateTaken: quiz.dateTaken,
                passed: quiz.score >= 70
            )
        }
        
        return QuizPerformanceData(
            averageScore: avgScore,
            totalQuizzesTaken: quizzes.count,
            totalQuizzesPassed: passed,
            totalQuizzesFailed: failed,
            bestScore: bestScore,
            recentQuizzes: Array(recentQuizzes)
        )
    }
    
    private func mapToRecentCourses(enrollments: [PerformanceEnrollment]) -> [CourseProgressItem] {
        return enrollments.prefix(5).map { enrollment in
            let remainingTime = enrollment.duration.flatMap { duration -> String? in
                let totalMinutes = parseDuration(duration)
                let remainingMinutes = Int(Double(totalMinutes) * (1 - enrollment.progress / 100))
                let hours = remainingMinutes / 60
                let minutes = remainingMinutes % 60
                return hours > 0 ? "\(hours)h \(minutes)m left" : "\(minutes)m left"
            }
            
            return CourseProgressItem(
                id: enrollment.id,
                title: enrollment.title,
                progress: enrollment.progress,
                thumbnailUrl: enrollment.thumbnailUrl,
                lastAccessed: enrollment.lastAccessed,
                remainingTime: remainingTime
            )
        }
    }
    
    private func generateInsights(enrollments: [PerformanceEnrollment], quizzes: [PerformanceQuiz], streak: Int) -> [LearningInsight] {
        var insights: [LearningInsight] = []
        
        // Streak insight
        if streak >= 7 {
            insights.append(LearningInsight(
                icon: "flame.fill",
                title: "🔥 \(streak) Day Streak!",
                description: "Amazing consistency! You're on fire. Keep up the great work!",
                type: .achievement
            ))
        } else if streak > 0 {
            insights.append(LearningInsight(
                icon: "flame.fill",
                title: "Building Momentum",
                description: "You have a \(streak)-day streak! Just \(7 - streak) more days to reach a week.",
                type: .goal
            ))
        } else {
            insights.append(LearningInsight(
                icon: "lightbulb.fill",
                title: "Start Your Streak",
                description: "Complete a lesson today to start building your learning streak!",
                type: .tip
            ))
        }
        
        // Quiz performance insight
        let avgQuizScore = quizzes.isEmpty ? 0 : quizzes.reduce(0) { $0 + $1.score } / quizzes.count
        if avgQuizScore >= 90 {
            insights.append(LearningInsight(
                icon: "star.fill",
                title: "Quiz Master",
                description: "Your \(avgQuizScore)% average is exceptional! You're mastering the material.",
                type: .achievement
            ))
        } else if avgQuizScore >= 70 {
            insights.append(LearningInsight(
                icon: "chart.line.uptrend.xyaxis",
                title: "Solid Performance",
                description: "Your \(avgQuizScore)% quiz average shows good understanding. Keep practicing!",
                type: .tip
            ))
        } else if !quizzes.isEmpty {
            insights.append(LearningInsight(
                icon: "exclamationmark.triangle.fill",
                title: "Room for Improvement",
                description: "Consider reviewing course material before taking quizzes to boost your score.",
                type: .warning
            ))
        }
        
        // Course completion insight
        let completedCourses = enrollments.filter { $0.progress >= 100 }.count
        let inProgressCourses = enrollments.filter { $0.progress > 0 && $0.progress < 100 }.count
        
        if completedCourses > 0 {
            insights.append(LearningInsight(
                icon: "checkmark.seal.fill",
                title: "Courses Completed",
                description: "You've completed \(completedCourses) course\(completedCourses > 1 ? "s" : "")! Great progress on your learning journey.",
                type: .achievement
            ))
        }
        
        if inProgressCourses > 0 {
            let nearCompletion = enrollments.filter { $0.progress >= 80 && $0.progress < 100 }
            if let almostDone = nearCompletion.first {
                insights.append(LearningInsight(
                    icon: "target",
                    title: "Almost There!",
                    description: "\"\(almostDone.title)\" is at \(Int(almostDone.progress))%. A little more effort to finish!",
                    type: .goal
                ))
            }
        }
        
        return insights
    }
    
    // MARK: - Helpers
    
    private func parseDuration(_ duration: String) -> Int {
        var totalMinutes = 0
        
        let components = duration.components(separatedBy: " ")
        for component in components {
            if component.contains("h") {
                if let hours = Int(component.replacingOccurrences(of: "h", with: "")) {
                    totalMinutes += hours * 60
                }
            } else if component.contains("m") {
                if let minutes = Int(component.replacingOccurrences(of: "m", with: "")) {
                    totalMinutes += minutes
                }
            }
        }
        
        if totalMinutes == 0 {
            let numbers = duration.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
            if numbers.count >= 2 {
                totalMinutes = numbers[0] * 60 + numbers[1]
            } else if numbers.count == 1 {
                totalMinutes = numbers[0] * 60
            }
        }
        
        return totalMinutes
    }
}

// MARK: - Internal Data Models (Prefixed to avoid naming conflicts)

struct PerformanceEnrollment {
    let id: UUID
    let courseId: UUID
    let title: String
    let progress: Double
    let lastAccessed: Date?
    let enrolledAt: Date?
    let duration: String?
    let thumbnailUrl: String?
}

struct PerformanceQuiz {
    let id: UUID
    let quizId: UUID
    let title: String
    let score: Int
    let correctAnswers: Int
    let incorrectAnswers: Int
    let totalQuestions: Int
    let dateTaken: Date
    let timeSpentSeconds: Int?
}
