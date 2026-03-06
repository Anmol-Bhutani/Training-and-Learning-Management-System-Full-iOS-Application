

import Foundation
import Supabase
import SwiftUI
import Combine

@MainActor
final class LearnerProfileViewModel: ObservableObject {
    
    // MARK: - Published State
    @Published var profile: LearnerProfileData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    
    // MARK: - Public API
    func fetchProfile() {
        print("🟢 LearnerProfileViewModel.fetchProfile()")
        Task { await loadProfile() }
    }
    
    // MARK: - Core Loader
    private func loadProfile() async {
        isLoading = true
        errorMessage = nil
        
        do {
            print("🟡 STEP 1: Fetching authenticated user")
            
            let session = try await client.auth.session
            let userID = session.user.id
            print("🆔 User ID:", userID)
            
            print("🟡 STEP 2: Fetching profile from learnerprofiles")
            
            let response: UserProfileResponse = try await client
                .from("learnerprofiles")
                .select("""
                    id,
                    id,
                    first_name,
                    last_name,
                    email,
                    role,
                    department,
                    avatar_url,
                    phone,
                    created_at,
                    last_password_reset
                """)
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            print("✅ Profile fetched from DB")
            
            // 🔐 SAFETY CHECK (learner only)
            // Relaxed check for debugging
            if response.role.lowercased() != "learner" {
                print("⚠️ Role warning: \(response.role)")
            }
            
            print("🟡 STEP 3: Fetching enrollments to calculate stats")
            
            // Fetch enrollments with course details
            struct EnrollmentWithCourse: Decodable {
                let id: UUID
                let progress: Double
                let course_id: UUID
                let last_accessed: Date?
                let new_courses: CourseDetails?
                
                struct CourseDetails: Decodable {
                    let title: String
                    let duration: String?
                    let thumbnail_url: String?
                }
            }
            
            var enrollments: [EnrollmentWithCourse] = []
            do {
                enrollments = try await client
                    .from("course_enrollments")
                    .select("""
                        id,
                        progress,
                        course_id,
                        last_accessed,
                        new_courses!inner(title, duration, thumbnail_url)
                    """)
                    .eq("user_id", value: userID)
                    .order("last_accessed", ascending: false)
                    .execute()
                    .value
                print("✅ Fetched \(enrollments.count) enrollments")
            } catch {
                print("⚠️ Enrollments not found or error: \(error.localizedDescription)")
                // Fall back to mock data for demonstration
                enrollments = []
            }
            
            // Filter for unique courses to prevent stat discrepancy
            let uniqueEnrollments = Dictionary(grouping: enrollments, by: { $0.course_id })
                .compactMapValues { $0.max(by: { $1.progress > $0.progress }) }
                .values
            
            // Calculate stats from unique enrollments
            let coursesEnrolled = uniqueEnrollments.count
            
            // Calculate total hours from course durations
            var totalMinutes = 0
            var coursesWithDuration = 0
            
            for enrollment in enrollments {
                if let duration = enrollment.new_courses?.duration {
                    let durationMinutes = parseDuration(duration)
                    if durationMinutes > 0 {
                        // Apply progress percentage to duration
                        let progressPercentage = enrollment.progress / 100.0
                        totalMinutes += Int(Double(durationMinutes) * progressPercentage)
                        coursesWithDuration += 1
                    }
                }
            }
            
            // Fallback: If no courses have duration, estimate based on progress
            // Assume average 30 minutes per 10% progress
            if coursesWithDuration == 0 && !enrollments.isEmpty {
                for enrollment in enrollments {
                    let progressPercentage = enrollment.progress / 100.0
                    totalMinutes += Int(progressPercentage * 300) // 300 min = 5 hours average course
                }
            }
            
            let hoursSpent = totalMinutes / 60
            
            // Count certifications (completed courses with progress >= 100)
            let certificationsAchieved = enrollments.filter { $0.progress >= 100.0 }.count
            
            
            // Use real calculated values (no dummy fallbacks)
            print("📊 Calculated stats: \(coursesEnrolled) courses, \(hoursSpent)h (\(coursesWithDuration) with duration), \(certificationsAchieved) certs")

            
            print("🟡 STEP 4: Fetching quiz results")
            
            var quizResults: [QuizResultResponse] = []
            do {
                quizResults = try await client
                    .from("quiz_results")
                    .select("*, quizzes:quiz_id(title)") // Re-added join
                    .eq("learner_id", value: userID)
                    .order("date_taken", ascending: false)
                    .limit(10)
                    .execute()
                    .value
                print("✅ Fetched \(quizResults.count) quiz results")
            } catch {
                print("⚠️ Quiz results not found or error: \(error.localizedDescription)")
            }
            
            // Calculate overall completion percentage (average progress across all courses)
            let overallCompletion: Int
            if enrollments.isEmpty {
                overallCompletion = 0
            } else {
                let totalProgress = enrollments.reduce(0.0) { $0 + $1.progress }
                overallCompletion = Int(totalProgress / Double(enrollments.count))
            }
            
            print("📊 Overall completion: \(overallCompletion)%")
            
            let calculatedStats = LearnerStatsResponse(
                id: userID,
                courses_enrolled: coursesEnrolled,
                hours_spent: hoursSpent,
                certifications_achieved: certificationsAchieved,
                overall_completion: overallCompletion,
                ahead_courses: 0,
                average_quiz_score: 0,
                updated_at: nil
            )
            
            // Map enrollments to recent courses
            let recentCourses = enrollments.prefix(10).map { enrollment in
                LearnerCourseProgress(
                    id: enrollment.id,
                    courseId: enrollment.course_id,
                    title: enrollment.new_courses?.title ?? "Unknown Course",
                    progress: enrollment.progress,
                    thumbnailUrl: enrollment.new_courses?.thumbnail_url,
                    isCompleted: enrollment.progress >= 100,
                    lastAccessed: enrollment.last_accessed
                )
            }
            
            profile = mapToUI(response, stats: calculatedStats, quizzes: quizResults, courses: Array(recentCourses))
            
            print("✅ Learner profile ready for UI")
            
        } catch {
            print("❌ ERROR loading learner profile")
            dump(error)
            errorMessage = "Unable to load profile. Please try again."
        }
        
        isLoading = false
    }
    
    // MARK: - Helper: Parse duration string like "8h 30m" to total minutes
    private func parseDuration(_ duration: String) -> Int {
        var totalMinutes = 0
        
        // Match patterns like "8h 30m", "2h", "45m"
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
        
        return totalMinutes
    }
    
    // MARK: - Logout
    func logOut() {
        print("🔴 LearnerProfileViewModel.logOut()")
        
        Task {
            await AuthService.shared.logout()
            RoleRouter.shared.reset()
            print("🔓 Logout complete, router reset")
        }
    }
    
    // MARK: - Mapping
    private func mapToUI(_ r: UserProfileResponse, stats: LearnerStatsResponse, quizzes: [QuizResultResponse], courses: [LearnerCourseProgress]) -> LearnerProfileData {
        
        // Add cache-busting timestamp to avatar URL
        let avatarWithTimestamp: String
        if let url = r.avatar_url, !url.isEmpty {
            avatarWithTimestamp = url + "?t=\(Date().timeIntervalSince1970)"
        } else {
            avatarWithTimestamp = ""
        }
        
        // Format quiz results for UI
        let formattedQuizzes = quizzes.map { quiz -> LearnerQuizResult in
            // `quiz.date_taken` is a Date? (timestamptz). Use it directly if available.
            let date = quiz.date_taken ?? Date()
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "MMM d"
            let dateString = displayFormatter.string(from: date)
            
            return LearnerQuizResult(
                id: quiz.id,
                quizId: quiz.quiz_id ?? UUID(),
                title: quiz.quiz_title ?? (quiz.quizzes?.title ?? "Untitled Quiz"),
                date: dateString,
                score: quiz.score ?? 0,
                correct: quiz.correct_answers ?? 0,
                incorrect: quiz.incorrect_answers ?? 0,
                totalQuestions: quiz.total_questions ?? 0
            )
            
        }
        
        // Calculate average quiz score
        let avgCompletion: Int
        if !formattedQuizzes.isEmpty {
            avgCompletion = quizzes.reduce(0) { $0 + ($1.score ?? 0) } / quizzes.count
        } else {
            avgCompletion = 0
        }
        
        return LearnerProfileData(
            user: LearnerUser(
                id: r.id,
                name: "\(r.first_name) \(r.last_name ?? "")",
                email: r.email,
                department: r.department,
                avatarUrl: avatarWithTimestamp
            ),
            progress: LearnerProgress(
                overallCompletion: stats.overall_completion ?? (stats.courses_enrolled > 0 ? Int(Double(stats.certifications_achieved) / Double(stats.courses_enrolled) * 100) : 0),
                aheadCourses: stats.ahead_courses ?? 0,
                averageQuizScore: avgCompletion
            ),
            stats: LearnerProfileStats(
                coursesEnrolled: stats.courses_enrolled,
                hoursSpent: stats.hours_spent,
                certificationsAchieved: stats.certifications_achieved
            ),
            recentQuizzes: formattedQuizzes,
            recentCourses: courses,
            preferences: LearnerPreferences(),
            appInfo: LearnerAppInfo(
                version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
                build: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
            )
        )
    }
}
