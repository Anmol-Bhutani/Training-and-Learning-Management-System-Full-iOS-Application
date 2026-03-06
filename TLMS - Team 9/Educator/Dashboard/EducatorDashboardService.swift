
import Foundation
import Supabase


final class EducatorDashboardService {
    
    static let shared = EducatorDashboardService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    func fetchDashboardStats(educatorID: UUID) async throws -> EducatorDashboardStats {
        
        // 1. Fetch Courses ID & Title created by this educator
        struct CourseInfo: Decodable {
            let id: UUID
            let title: String
        }
        
        // Note: Using 'id, title' in select
        let courses: [CourseInfo] = try await client
            .from("new_courses")
            .select("id, title")
            .eq("instructor_id", value: educatorID)
            .execute()
            .value
        
        let courseIDs = courses.map { $0.id }
        
        if courseIDs.isEmpty {
            return .empty
        }
        
        // 2. Fetch Enrollments for these courses
        struct EnrollmentRow: Decodable {
            let user_id: UUID
            let course_id: UUID?
            let created_at: Date
        }
        
        // We need course_id to group by course for the Donut Chart
        let enrollments: [EnrollmentRow] = try await client
            .from("course_enrollments")
            .select("user_id, course_id, created_at")
            .in("course_id", values: courseIDs)
            .execute()
            .value
        
        let activeLearners = Set(enrollments.map { $0.user_id }).count
        let totalEnrollments = activeLearners // Unique learners across all educator courses
        
        // 3. Process Top Active Courses (Donut Chart)
        var courseCounts: [UUID: Int] = [:]
        for enrollment in enrollments {
            if let cid = enrollment.course_id {
                courseCounts[cid, default: 0] += 1
            }
        }
        
        // Map course IDs back to titles
        var topCourses: [CourseEnrollmentCount] = []
        for course in courses {
            if let count = courseCounts[course.id], count > 0 {
                topCourses.append(CourseEnrollmentCount(course_title: course.title, count: count))
            }
        }
        
        // Sort by count descending and take top 4
        topCourses.sort { $0.count > $1.count }
        let limitedTopCourses = Array(topCourses.prefix(4))
        
        // 4. Engagement Trend
        var engagementTrend: [DailyEngagement] = []
        let calendar = Calendar.current
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "EEE"
        
        for i in (0..<7).reversed() {
            if let date = calendar.date(byAdding: .day, value: -i, to: Date()) {
                let dayLabel = dateFormatter.string(from: date)
                let count = enrollments.filter { calendar.isDate($0.created_at, inSameDayAs: date) }.count
                engagementTrend.append(DailyEngagement(day_label: dayLabel, active_count: count))
            }
        }
        
        return EducatorDashboardStats(
            total_enrollments: totalEnrollments,
            active_learners: activeLearners,
            top_courses: limitedTopCourses,
            engagement_trend: engagementTrend
        )
    }

    
    // MARK: - Enrolled Students
    
    struct EnrolledStudent: Identifiable, Decodable {
        let id: UUID // user_id
        let name: String
        let courseName: String
        let enrolledDate: Date
        let imageName: String?
        
        // Helper to map DB row to internal model
        init(id: UUID, name: String, courseName: String, enrolledDate: Date, imageName: String?) {
            self.id = id
            self.name = name
            self.courseName = courseName
            self.enrolledDate = enrolledDate
            self.imageName = imageName
        }
    }
    
    func fetchEnrolledStudents(educatorID: UUID) async throws -> [EnrolledStudent] {
        // 1. Fetch courses by educator
        struct CourseID: Decodable {
            let id: UUID
            let title: String
        }
        
        let courses: [CourseID] = try await client
            .from("new_courses")
            .select("id, title")
            .eq("instructor_id", value: educatorID)
            .execute()
            .value
            
        let courseIDs = courses.map { $0.id }
        let courseMap = Dictionary(uniqueKeysWithValues: courses.map { ($0.id, $0.title) })
        
        if courseIDs.isEmpty { return [] }
        
        // 2. Fetch enrollments with learner profile info
        struct EnrollmentWithProfile: Decodable {
            let user_id: UUID
            let course_id: UUID
            let created_at: Date
            let learnerprofiles: Profile?
            
            struct Profile: Decodable {
                let full_name: String?
                let avatar_url: String?
            }
        }
        
        let rawEnrollments: [EnrollmentWithProfile] = try await client
            .from("course_enrollments")
            .select("""
                user_id,
                course_id,
                created_at,
                learnerprofiles: user_id (full_name, avatar_url)
            """)
            .in("course_id", values: courseIDs)
            .order("created_at", ascending: false)
            .execute()
            .value
            
        // 3. Map to EnrolledStudent model and filter for unique users
        var uniqueStudents: [UUID: EnrolledStudent] = [:]
        for row in rawEnrollments {
            if uniqueStudents[row.user_id] == nil {
                uniqueStudents[row.user_id] = EnrolledStudent(
                    id: row.user_id,
                    name: row.learnerprofiles?.full_name ?? "Unknown Student",
                    courseName: courseMap[row.course_id] ?? "Unknown Course",
                    enrolledDate: row.created_at,
                    imageName: row.learnerprofiles?.avatar_url
                )
            }
        }
        
        return Array(uniqueStudents.values).sorted { $0.enrolledDate > $1.enrolledDate }
    }

    // MARK: - Learner Enrollments for Educator
    
    struct LearnerEnrollment: Identifiable, Decodable {
        let id: UUID // enrollment id
        let courseId: UUID
        let courseTitle: String
        let progress: Double
        let enrolledDate: Date
    }
    
    func fetchLearnerEnrollments(learnerID: UUID, educatorID: UUID) async throws -> [LearnerEnrollment] {
        // 1. Fetch courses by educator
        struct CourseID: Decodable {
            let id: UUID
            let title: String
        }
        
        let courses: [CourseID] = try await client
            .from("new_courses")
            .select("id, title")
            .eq("instructor_id", value: educatorID)
            .execute()
            .value
            
        let courseIDs = courses.map { $0.id }
        let courseMap = Dictionary(uniqueKeysWithValues: courses.map { ($0.id, $0.title) })
        
        if courseIDs.isEmpty { return [] }
        
        // 2. Fetch enrollments for this learner in those courses
        struct RawEnrollment: Decodable {
            let id: UUID
            let course_id: UUID
            let progress: Double
            let created_at: Date
        }
        
        let enrollments: [RawEnrollment] = try await client
            .from("course_enrollments")
            .select("id, course_id, progress, created_at")
            .eq("user_id", value: learnerID)
            .in("course_id", values: courseIDs)
            .order("created_at", ascending: false)
            .execute()
            .value
            
        // 3. Map to LearnerEnrollment model and filter for unique courses
        var uniqueEnrollments: [UUID: LearnerEnrollment] = [:]
        for row in enrollments {
            if uniqueEnrollments[row.course_id] == nil {
                uniqueEnrollments[row.course_id] = LearnerEnrollment(
                    id: row.id,
                    courseId: row.course_id,
                    courseTitle: courseMap[row.course_id] ?? "Unknown Course",
                    progress: row.progress,
                    enrolledDate: row.created_at
                )
            }
        }
        
        return Array(uniqueEnrollments.values).sorted { $0.enrolledDate > $1.enrolledDate }
    }

    // MARK: - Course Details (Score Distribution)
    
    struct CourseDetailStats {
        let students: [EnrolledStudent]
        let distribution: [Int] // [0-40, 41-60, 61-80, 81-100]
    }
    
    func fetchCourseDetails(courseID: UUID) async throws -> CourseDetailStats {
        // 1. Fetch enrollments with learner profile info & progress
        struct EnrollmentWithProgress: Decodable {
            let user_id: UUID
            let course_id: UUID
            let created_at: Date
            let progress: Double // Assuming progress is 0-100
            let learnerprofiles: Profile?
            
            struct Profile: Decodable {
                let full_name: String?
                let avatar_url: String?
            }
        }
        
        let rawEnrollments: [EnrollmentWithProgress] = try await client
            .from("course_enrollments")
            .select("""
                user_id,
                course_id,
                created_at,
                progress,
                learnerprofiles: user_id (full_name, avatar_url)
            """)
            .eq("course_id", value: courseID)
            .order("created_at", ascending: false)
            .execute()
            .value
        
        // 2. Map to EnrolledStudent
        let students = rawEnrollments.map { row in
            EnrolledStudent(
                id: row.user_id,
                name: row.learnerprofiles?.full_name ?? "Unknown Student",
                courseName: "", // Context is known
                enrolledDate: row.created_at,
                imageName: row.learnerprofiles?.avatar_url
            )
        }
        
        // 3. Calculate Distribution
        // Ranges: 0-40, 41-60, 61-80, 81-100
        var dist = [0, 0, 0, 0]
        
        for row in rawEnrollments {
            let p = row.progress
            if p <= 40 {
                dist[0] += 1
            } else if p <= 60 {
                dist[1] += 1
            } else if p <= 80 {
                dist[2] += 1
            } else {
                dist[3] += 1
            }
        }
        
        return CourseDetailStats(students: students, distribution: dist)
    }

    // MARK: - Student Performance Detail
    
    struct StudentPerformanceStats {
        let modulesCompleted: Int
        let totalModules: Int
        let totalQuizzes: Int
        let timeSpent: String
        let activities: [StudentActivity]
    }
    
    struct StudentActivity: Identifiable, Decodable {
        let id: UUID
        let title: String
        let date: Date
        let score: Int?
        let status: String
        let type: String // "quiz", "assessment", "module"
    }

    func fetchStudentPerformance(studentID: UUID, courseID: UUID) async throws -> StudentPerformanceStats {
        // 1. Fetch Enrollment & Course Duration
        struct PerformanceData: Decodable {
            let progress: Double
            let last_accessed: Date?
            let new_courses: CourseInfo?
            
            struct CourseInfo: Decodable {
                let duration: String?
            }
        }
        
        let enrollmentResponse: [PerformanceData] = try await client
            .from("course_enrollments")
            .select("""
                progress, 
                last_accessed,
                new_courses(duration)
            """)
            .match(["user_id": studentID, "course_id": courseID])
            .execute()
            .value
            
        let enrollment = enrollmentResponse.first
                   
        // 2. Fetch Total Modules for this course
        struct ModuleID: Decodable { let id: UUID }
        let modulesResponse: [ModuleID] = try await client
            .from("course_modules")
            .select("id")
            .eq("course_id", value: courseID)
            .execute()
            .value
        
        let totalModules = modulesResponse.count
        let progress = enrollment?.progress ?? 0.0
        let modulesCompleted = Int((progress / 100.0) * Double(totalModules))
             
        // 3. Calculate Time Spent
        let durationString = enrollment?.new_courses?.duration ?? "0h 0m"
        let totalMinutes = parseDuration(durationString)
        let spentMinutes = Int(Double(totalMinutes) * (progress / 100.0))
               
        let timeSpent = if spentMinutes >= 60 {
            "\(spentMinutes / 60)h \(spentMinutes % 60)m"
        } else {
            "\(spentMinutes)m"
        }
        
        // 3.5 Fetch Quiz Count for this course
        struct QuizID: Decodable { let id: UUID }
        let quizzesResponse: [QuizID] = try await client
            .from("quizzes")
            .select("id")
            .eq("course_id", value: courseID)
            .execute()
            .value
        let totalQuizzes = quizzesResponse.count
               
        // 4. Fetch Recent Activity (Last 30 Days)
        var activities: [StudentActivity] = []
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let isoDate = ISO8601DateFormatter().string(from: thirtyDaysAgo)
        
        // A. Course Access Activity (Derived)
        if let lastAccessed = enrollment?.last_accessed, lastAccessed >= thirtyDaysAgo {
            activities.append(StudentActivity(
                id: UUID(),
                title: "Accessed Course",
                date: lastAccessed,
                score: nil,
                status: "Viewed",
                type: "module"
            ))
        }
               
        // B. Quiz Results
        do {
            struct QuizResultRow: Decodable {
                let id: UUID
                let date_taken: Date
                let score: Int
                let quizzes: QuizTitle?
                
                struct QuizTitle: Decodable {
                    let title: String
                }
            }
            
            let quizResults: [QuizResultRow] = try await client
                .from("quiz_results")
                .select("id, date_taken, score, quizzes:quiz_id(title)")
                .eq("learner_id", value: studentID)
                .eq("course_id", value: courseID) // Only show quizzes for THIS course
                .gte("date_taken", value: isoDate)
                .order("date_taken", ascending: false)
                .execute()
                .value
            
            let quizActivities = quizResults.map { row in
                StudentActivity(
                    id: row.id,
                    title: row.quizzes?.title ?? "Quiz",
                    date: row.date_taken,
                    score: row.score,
                    status: row.score >= 80 ? "Passed" : "Failed",
                    type: "quiz"
                )
            }
            activities.append(contentsOf: quizActivities)
            
        } catch {
            print("⚠️ Could not fetch quiz_results for performance: \(error)")
        }
        
        // C. Lesson Completions
        do {
            struct LessonCompletionRow: Decodable {
                let id: UUID
                let completed_at: Date
                let lessons: LessonTitle?
                
                struct LessonTitle: Decodable {
                    let title: String
                }
            }
            
            let lessonCompletions: [LessonCompletionRow] = try await client
                .from("lesson_completions")
                .select("id, completed_at, lessons:lesson_id(title)")
                .eq("user_id", value: studentID)
                .gte("completed_at", value: isoDate)
                .order("completed_at", ascending: false)
                .execute()
                .value
            
            let lessonActivities = lessonCompletions.map { row in
                StudentActivity(
                    id: row.id,
                    title: row.lessons?.title ?? "Lesson",
                    date: row.completed_at,
                    score: nil,
                    status: "Completed",
                    type: "module" // Using 'module' type for generic lessons
                )
            }
            activities.append(contentsOf: lessonActivities)
            
        } catch {
            print("⚠️ Could not fetch lesson_completions for performance: \(error)")
        }
        
        // D. Course Status Activity (Derived from Progress)
        if progress >= 100 {
            activities.append(StudentActivity(
                id: UUID(),
                title: "Course Completed",
                date: enrollment?.last_accessed ?? Date(),
                score: 100,
                status: "Finished",
                type: "course_status"
            ))
        } else if progress > 0 {
            activities.append(StudentActivity(
                id: UUID(),
                title: "Course In Progress",
                date: enrollment?.last_accessed ?? Date(),
                score: Int(progress),
                status: "\(Int(progress))%",
                type: "course_status"
            ))
        }
               
        // Sort combined activities by date descending
        activities.sort { $0.date > $1.date }
        
        return StudentPerformanceStats(
            modulesCompleted: modulesCompleted,
            totalModules: totalModules,
            totalQuizzes: totalQuizzes,
            timeSpent: timeSpent,
            activities: activities
        )
    }

    // MARK: - Helper: Parse duration string like "8h 30m" to total minutes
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
        
        // Fallback: If no h/m, check if it's just minutes "45 min"
        if totalMinutes == 0 && duration.contains("min") {
            let digits = duration.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            totalMinutes = Int(digits) ?? 0
        }
        
        return totalMinutes
    }

    
    // MARK: - Course List
    
    struct CourseStats: Identifiable, Decodable {
        let id: UUID
        let title: String
        let status: String
        let rating: Double
        let studentCount: Int
    }
    
    func fetchCourses(educatorID: UUID) async throws -> [CourseStats] {
        struct CourseRow: Decodable {
            let id: UUID
            let title: String
            let status: String
            let rating: Double?
        }
        
        // 1. Fetch courses
        let courses: [CourseRow] = try await client
            .from("new_courses")
            .select("id, title, status, rating")
            .eq("instructor_id", value: educatorID)
            .execute()
            .value
        
        let courseIDs = courses.map { $0.id }
        if courseIDs.isEmpty { return [] }
        
        // 2. Fetch enrollment counts per course
        struct EnrollmentRow: Decodable {
            let course_id: UUID
        }
        
        let enrollments: [EnrollmentRow] = try await client
            .from("course_enrollments")
            .select("course_id")
            .in("course_id", values: courseIDs)
            .execute()
            .value
        
        var counts: [UUID: Int] = [:]
        for enrollment in enrollments {
            counts[enrollment.course_id, default: 0] += 1
        }
        
        // 3. Map to CourseStats
        return courses.map { course in
            CourseStats(
                id: course.id,
                title: course.title,
                status: course.status,
                rating: course.rating ?? 0.0,
                studentCount: counts[course.id] ?? 0
            )
        }
    }
}
