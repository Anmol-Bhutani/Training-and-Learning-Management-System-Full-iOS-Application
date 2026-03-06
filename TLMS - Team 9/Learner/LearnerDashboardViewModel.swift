
import Foundation
import Supabase
import Combine

@MainActor
final class LearnerDashboardViewModel: ObservableObject {
    
    @Published var userName: String = "User"
    @Published var avatarUrl: String = ""
    @Published var greeting: String = "Good Evening"
    
    @Published var recentEnrollments: [CourseEnrollment] = []
    @Published var stats: LearnerDashboardStats = .empty
    @Published var allEvents: [CalendarEvent] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    
    func fetchData() async {
        isLoading = true
        errorMessage = nil
        
        updateGreeting()
        
        // Run profile and enrollment fetch first as they are needed for other data
        await fetchProfile()
        await fetchEnrollments()
        
        // Run stats and events fetch in parallel after enrollments are available
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchStats() }
            group.addTask { await self.fetchEvents() }
        }
        
        isLoading = false
    }
    
    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: greeting = "Good Morning"
        case 12..<17: greeting = "Good Afternoon"
        default: greeting = "Good Evening"
        }
    }
    
    private func fetchProfile() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            struct Profile: Decodable {
                let first_name: String
                let avatar_url: String?
            }
            
            let profile: Profile = try await client
                .from("learnerprofiles")
                .select("first_name, avatar_url")
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            self.userName = profile.first_name
            self.avatarUrl = profile.avatar_url ?? ""
            
        } catch {
            print("⚠️ DashboardVM: Profile fetch failed")
        }
    }
    
    private func fetchEnrollments() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // Fetch recent enrollments with course data
            struct EnrollmentWithCourse: Decodable {
                let id: UUID
                let user_id: UUID
                let course_id: UUID
                let progress: Double
                let last_accessed: Date?
                let new_courses: CourseInfo?
                
                struct CourseInfo: Decodable {
                    let title: String
                    let thumbnail_url: String?
                    let duration: String?
                    let instructor_name_manual: String?
                }
            }
            
            let data: [EnrollmentWithCourse] = try await client
                .from("course_enrollments")
                .select("""
                    id,
                    user_id,
                    course_id,
                    progress,
                    last_accessed,
                    new_courses!inner(
                        title,
                        thumbnail_url,
                        duration,
                        instructor_name_manual
                    )
                """)
                .eq("user_id", value: userID)
                .eq("new_courses.status", value: "active") // Only show active courses
                .order("last_accessed", ascending: false)
                .limit(4)
                .execute()
                .value
            
            // Convert to CourseEnrollment model
            self.recentEnrollments = data.map { enrollment in
                let duration = enrollment.new_courses?.duration ?? "0h 0m"
                let remainingTime = calculateRemainingTime(duration: duration, progress: enrollment.progress)
                
                return CourseEnrollment(
                    id: enrollment.id,
                    user_id: enrollment.user_id,
                    course_id: enrollment.course_id,
                    progress: enrollment.progress,
                    last_accessed: enrollment.last_accessed ?? Date(),
                    current_module: getModuleForProgress(enrollment.progress),
                    remaining_time_label: enrollment.progress < 100 ? remainingTime : nil,
                    course_title: enrollment.new_courses?.title ?? "Unknown Course",
                    course_thumbnail_url: enrollment.new_courses?.thumbnail_url,
                    instructor_name: enrollment.new_courses?.instructor_name_manual
                )
            }
            
            print("✅ DashboardVM: Loaded \(recentEnrollments.count) enrollments from database")
            
        } catch {
            print("⚠️ DashboardVM: Enrollment fetch failed")
            dump(error)
            self.recentEnrollments = []
        }
    }
    
    private func fetchStats() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // Fetch enrollments to calculate stats
            struct EnrollmentData: Decodable {
                let course_id: UUID
                let progress: Double
                let new_courses: CourseInfo?
                
                struct CourseInfo: Decodable {
                    let duration: String?
                }
            }
            
            let enrollments: [EnrollmentData] = try await client
                .from("course_enrollments")
                .select("""
                    course_id,
                    progress,
                    new_courses(duration)
                """)
                .eq("user_id", value: userID)
                .eq("new_courses.status", value: "active")
                .execute()
                .value
            
            // Filter for unique courses to prevent stat discrepancy
            let uniqueEnrollments = Dictionary(grouping: enrollments, by: { $0.course_id })
                .compactMapValues { $0.max(by: { $1.progress > $0.progress }) }
                .values
            
            let coursesEnrolled = uniqueEnrollments.count
            let certificationsAchieved = uniqueEnrollments.filter { $0.progress >= 100 }.count
            
            // Calculate total hours from course durations with robust parsing
            var totalMinutes = 0
            var coursesWithDuration = 0
            
            for enrollment in uniqueEnrollments {
                if let duration = enrollment.new_courses?.duration {
                    let durationMinutes = parseDuration(duration)
                    if durationMinutes > 0 {
                        let progressRatio = enrollment.progress / 100.0
                        totalMinutes += Int(Double(durationMinutes) * progressRatio)
                        coursesWithDuration += 1
                    }
                }
            }
            
            // Fallback: If no courses have duration, estimate based on progress
            // Assume average 5 hours (300 min) per course
            if coursesWithDuration == 0 && !Array(uniqueEnrollments).isEmpty {
                for enrollment in uniqueEnrollments {
                    let progressRatio = enrollment.progress / 100.0
                    totalMinutes += Int(progressRatio * 300) // 300 min = 5 hours average
                }
            }
            
            let hoursSpent = totalMinutes / 60
            
            let streak = await calculateStreak(for: userID)
            
            self.stats = LearnerDashboardStats(
                courses_enrolled: coursesEnrolled,
                hours_spent: hoursSpent,
                certifications_achieved: certificationsAchieved,
                streak_days: streak
            )
            
            print("✅ DashboardVM: Stats - Courses: \(coursesEnrolled), Hours: \(hoursSpent)h (\(coursesWithDuration) with duration), Certs: \(certificationsAchieved), Streak: \(streak ?? 0)")
            
        } catch {
            print("⚠️ DashboardVM: Stats fetch failed")
            dump(error)
            self.stats = .empty
        }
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
        
        // Fallback: Try parsing numeric strings like "8 30" or just numbers
        if totalMinutes == 0 {
            let numericComponents = duration.components(separatedBy: CharacterSet.decimalDigits.inverted)
            let numbers = numericComponents.compactMap { Int($0) }
            if numbers.count >= 2 {
                totalMinutes = numbers[0] * 60 + numbers[1]
            } else if numbers.count == 1 {
                totalMinutes = numbers[0] * 60 // Assume hours if single number
            }
        }
        
        return totalMinutes
    }
    
    private func fetchEvents() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // Fetch calendar events from database starting from today
            var events: [CalendarEvent] = []
            
            do {
                let startOfToday = Calendar.current.startOfDay(for: Date())
                events = try await client
                    .from("calendar_events")
                    .select()
                    .eq("user_id", value: userID)
                    .gte("event_date", value: startOfToday.ISO8601Format())
                    .order("event_date", ascending: true)
                    .execute()
                    .value
                
                print("✅ DashboardVM: Loaded \(events.count) events from calendar_events table")
            } catch {
                print("⚠️ DashboardVM: calendar_events table not available: \(error.localizedDescription)")
            }
            
            // If no events from database, generate from enrolled courses
            if events.isEmpty && !recentEnrollments.isEmpty {
                events = generateEventsFromEnrollments()
                print("✅ DashboardVM: Generated \(events.count) events from enrollments")
            }
            
            self.allEvents = events
            
        } catch {
            print("⚠️ DashboardVM: Events fetch failed")
            dump(error)
            self.allEvents = []
        }
    }
    
    // MARK: - Generate Events from Enrollments
    private func generateEventsFromEnrollments() -> [CalendarEvent] {
        var events: [CalendarEvent] = []
        let calendar = Calendar.current
        let today = Date()
        
        for (index, enrollment) in recentEnrollments.prefix(3).enumerated() {
            guard let courseTitle = enrollment.course_title else { continue }
            
            // Skip completed courses
            if enrollment.progress >= 100 { continue }
            
            // Generate study session for today or tomorrow
            if let studyDate = calendar.date(byAdding: .day, value: index, to: today) {
                let studyEvent = CalendarEvent(
                    id: UUID(),
                    user_id: enrollment.user_id,
                    course_id: enrollment.course_id,
                    title: "Continue: \(courseTitle)",
                    event_type: "class",
                    event_date: studyDate,
                    time_label: enrollment.progress < 50 ? "Morning" : "Evening"
                )
                events.append(studyEvent)
            }
            
            // Generate quiz reminder for courses with progress > 50%
            if enrollment.progress >= 50 && enrollment.progress < 100 {
                if let quizDate = calendar.date(byAdding: .day, value: 3 + index, to: today) {
                    let quizEvent = CalendarEvent(
                        id: UUID(),
                        user_id: enrollment.user_id,
                        course_id: enrollment.course_id,
                        title: "\(courseTitle) - Quiz",
                        event_type: "test",
                        event_date: quizDate,
                        time_label: "10:00 AM"
                    )
                    events.append(quizEvent)
                }
            }
            
            // Generate assignment for courses in progress
            if enrollment.progress > 0 && enrollment.progress < 80 {
                if let assignmentDate = calendar.date(byAdding: .day, value: 5 + index, to: today) {
                    let assignmentEvent = CalendarEvent(
                        id: UUID(),
                        user_id: enrollment.user_id,
                        course_id: enrollment.course_id,
                        title: "\(courseTitle) - Practice",
                        event_type: "assignment",
                        event_date: assignmentDate,
                        time_label: "Due by EOD"
                    )
                    events.append(assignmentEvent)
                }
            }
        }
        
        // Sort by date
        return events.sorted { $0.event_date < $1.event_date }
    }
    
    // Helper functions
    private func calculateRemainingTime(duration: String, progress: Double) -> String {
        let components = duration.components(separatedBy: CharacterSet.decimalDigits.inverted)
        let numbers = components.compactMap { Int($0) }
        
        guard numbers.count >= 2 else { return "Time remaining" }
        
        let totalMinutes = numbers[0] * 60 + numbers[1]
        let remainingMinutes = Int(Double(totalMinutes) * (1 - progress / 100))
        
        let hours = remainingMinutes / 60
        let minutes = remainingMinutes % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else {
            return "\(minutes)m left"
        }
    }
    
    private func getModuleForProgress(_ progress: Double) -> String? {
        if progress < 25 {
            return "Module 1: Introduction"
        } else if progress < 50 {
            return "Module 2"
        } else if progress < 75 {
            return "Module 3"
        } else if progress < 100 {
            return "Module 4"
        }
        return nil
    }
    
    // MARK: - Streak Calculation
    private func calculateStreak(for userID: UUID) async -> Int {
        // Try user_activity table first
        do {
            struct ActivityDate: Decodable {
                let activity_date: Date
            }
            
            let activities: [ActivityDate] = try await client
                .from("user_activity")
                .select("activity_date")
                .eq("user_id", value: userID)
                .order("activity_date", ascending: false)
                .execute()
                .value
            
            if !activities.isEmpty {
                let streak = calculateConsecutiveDays(from: activities.map { $0.activity_date })
                print("🔥 Calculated streak from user_activity: \(streak) days")
                return streak
            }
        } catch {
            print("⚠️ user_activity table not available: \(error.localizedDescription)")
        }
        
        // Fallback: Try lesson_completions table
        do {
            struct CompletionDate: Decodable {
                let completed_at: Date
            }
            
            let completions: [CompletionDate] = try await client
                .from("lesson_completions")
                .select("completed_at")
                .eq("user_id", value: userID)
                .order("completed_at", ascending: false)
                .execute()
                .value
            
            if !completions.isEmpty {
                let streak = calculateConsecutiveDays(from: completions.map { $0.completed_at })
                print("🔥 Calculated streak from lesson_completions: \(streak) days")
                return streak
            }
        } catch {
            print("⚠️ lesson_completions table not available: \(error.localizedDescription)")
        }
        
        // Fallback: Calculate based on last_accessed from enrollments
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
            
            let accessDates = enrollments.compactMap { $0.last_accessed }
            if !accessDates.isEmpty {
                let streak = calculateConsecutiveDays(from: accessDates)
                print("🔥 Calculated streak from enrollments: \(streak) days")
                return streak
            }
        } catch {
            print("⚠️ Enrollment streak calculation failed: \(error.localizedDescription)")
        }
        
        print("🔥 No streak data found, returning 0")
        return 0
    }
    
    // MARK: - Helper: Calculate consecutive days from dates
    private func calculateConsecutiveDays(from dates: [Date]) -> Int {
        guard !dates.isEmpty else { return 0 }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        
        // Get unique dates sorted descending
        let uniqueDates = Array(Set(dates.map { calendar.startOfDay(for: $0) })).sorted(by: >)
        
        guard let mostRecent = uniqueDates.first else { return 0 }
        
        // Streak only counts if there was activity today or yesterday
        if mostRecent < yesterday {
            return 0 // Streak broken
        }
        
        var streak = 0
        var checkDate = mostRecent
        
        for activityDate in uniqueDates {
            if calendar.isDate(activityDate, inSameDayAs: checkDate) {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if activityDate < checkDate {
                break // Gap found
            }
        }
        
        return streak
    }
}
