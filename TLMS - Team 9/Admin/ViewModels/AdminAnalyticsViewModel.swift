import SwiftUI
import Combine
import Supabase

// MARK: - Models

struct AnalyticsStat: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let growth: Double
    let icon: String
    var growthLabel: String? = nil
    
    var formattedGrowth: String {
        if let label = growthLabel {
            return label
        }
        return growth >= 0 ? "+\(Int(growth))%" : "\(Int(growth))%"
    }
}

struct CoursePerformance: Identifiable {
    let id = UUID()
    let name: String
    let completionRate: Double
    let avgScore: Int
    let iconSystemName: String 
    let color: Color
}

struct EnrollmentTrend: Identifiable {
    let id = UUID()
    let month: String
    let value: Double
}

// MARK: - Response Models for Supabase

struct CourseAnalyticsResponse: Codable {
    let course_id: UUID
    let course_title: String
    let total_enrollments: Int
    let completed_count: Int
    let avg_score: Double?
}

struct EnrollmentByMonth: Codable {
    let month: String
    let count: Int
}

// MARK: - ViewModel

@MainActor
class AdminAnalyticsViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var stats: [AnalyticsStat] = []
    @Published var coursePerformance: [CoursePerformance] = []
    @Published var enrollmentTrends: [EnrollmentTrend] = []
    @Published var regionalDistribution: [RegionalCount] = []
    @Published var isLoading = false
    @Published var activeFilterEducator: String? = nil
    
    // Filter State
    private var filterEducator: String? = nil
    
    init() {
        Task {
            await loadAnalyticsData()
        }
    }
    
    func loadAnalyticsData() async {
        print("📊 AdminAnalyticsViewModel: Loading analytics data from backend")
        isLoading = true
        
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchStatsData() }
            group.addTask { await self.fetchCoursePerformance() }
            group.addTask { await self.fetchEnrollmentTrends() }
            group.addTask { await self.fetchRegionalDistribution() }
        }
        
        isLoading = false
        print("✅ AdminAnalyticsViewModel: Analytics data loaded")
    }
    
    // MARK: - Fetch Stats Data
    
    private func fetchStatsData() async {
        print("📈 AdminAnalyticsViewModel: Fetching stats data")
        
        do {
            let calendar = Calendar.current
            let now = Date()
            
            // Time Windows: 2-Day Rolling Window
            // Current Period: [Now - 2 Days, Now]
            // Previous Period: [Now - 4 Days, Now - 2 Days)
            
            let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: now) ?? now
            let fourDaysAgo = calendar.date(byAdding: .day, value: -4, to: now) ?? now
            
            // ISO8601 Strings for Supabase
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let nowStr = isoFormatter.string(from: now)
            let twoDaysAgoStr = isoFormatter.string(from: twoDaysAgo)
            let fourDaysAgoStr = isoFormatter.string(from: fourDaysAgo)
            
            // --- Learners ---
            // Total Lifetime Count
            let learnersCount = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "learner")
                .execute()
                .count ?? 0
            
            // New Learners (Current Period: Last 2 Days)
            let newLearnersCurrent = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "learner")
                .gte("created_at", value: twoDaysAgoStr)
                .lte("created_at", value: nowStr)
                .execute()
                .count ?? 0
            
            // New Learners (Previous Period: 2 Days before)
            let newLearnersPrev = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "learner")
                .gte("created_at", value: fourDaysAgoStr)
                .lt("created_at", value: twoDaysAgoStr)
                .execute()
                .count ?? 0
            
            let learnersGrowth = newLearnersPrev > 0
                ? (Double(newLearnersCurrent - newLearnersPrev) / Double(newLearnersPrev)) * 100
                : 0.0
            
            let learnersGrowthLabel: String? = (newLearnersPrev == 0 && newLearnersCurrent > 0) ? "New" : nil
            
            // --- Educators ---
            // Total Lifetime Count
            let educatorsCount = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "educator")
                .execute()
                .count ?? 0
            
            // New Educators (Current Period)
            let newEducatorsCurrent = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "educator")
                .gte("created_at", value: twoDaysAgoStr)
                .lte("created_at", value: nowStr)
                .execute()
                .count ?? 0
            
            // New Educators (Previous Period)
            let newEducatorsPrev = try await client
                .from("learnerprofiles")
                .select("*", head: true, count: .exact)
                .eq("role", value: "educator")
                .gte("created_at", value: fourDaysAgoStr)
                .lt("created_at", value: twoDaysAgoStr)
                .execute()
                .count ?? 0
                
            let educatorsGrowth = newEducatorsPrev > 0
                ? (Double(newEducatorsCurrent - newEducatorsPrev) / Double(newEducatorsPrev)) * 100
                : 0.0
                
            let educatorsGrowthLabel: String? = (newEducatorsPrev == 0 && newEducatorsCurrent > 0) ? "New" : nil
            
            // --- Courses ---
            // Total Lifetime Count
            let coursesCount = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .execute()
                .count ?? 0
            
            // New Courses (Current Period)
            let newCoursesCurrent = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .gte("created_at", value: twoDaysAgoStr)
                .lte("created_at", value: nowStr)
                .execute()
                .count ?? 0
                
            // New Courses (Previous Period)
            let newCoursesPrev = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .gte("created_at", value: fourDaysAgoStr)
                .lt("created_at", value: twoDaysAgoStr)
                .execute()
                .count ?? 0
                
            let coursesGrowth = newCoursesPrev > 0
                ? (Double(newCoursesCurrent - newCoursesPrev) / Double(newCoursesPrev)) * 100
                : 0.0
                
            let coursesGrowthLabel: String? = (newCoursesPrev == 0 && newCoursesCurrent > 0) ? "New" : nil
            
            // --- Completion Rate ---
            // Metric: (Completed / Total Enrollments) * 100
            // Current Period: Last 2 Days
            // Current Period: Last 2 Days
            // Previous Period: 2 Days before Last 2 Days

            
            // Current Period (Last 2 Days)
            // Total Enrollments in period (created_at)
            let currentPeriodEnrollments = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .gte("created_at", value: twoDaysAgoStr)
                .lte("created_at", value: nowStr)
                .execute()
                .count ?? 0
            
            // Completed in period (progress = 100 AND last_accessed in period)
            // using last_accessed as proxy for completion time
            let currentPeriodCompletions = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .gte("progress", value: 100)
                .gte("last_accessed", value: twoDaysAgoStr)
                .lte("last_accessed", value: nowStr)
                .execute()
                .count ?? 0
            
            let currentRate = currentPeriodEnrollments > 0 
                ? (Double(currentPeriodCompletions) / Double(currentPeriodEnrollments)) * 100 
                : 0.0
            
            // Previous Period (2 Days before)
            let prevPeriodEnrollments = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .gte("created_at", value: fourDaysAgoStr)
                .lt("created_at", value: twoDaysAgoStr)
                .execute()
                .count ?? 0
            
            let prevPeriodCompletions = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .gte("progress", value: 100)
                .gte("last_accessed", value: fourDaysAgoStr)
                .lt("last_accessed", value: twoDaysAgoStr)
                .execute()
                .count ?? 0
            
            let prevRate = prevPeriodEnrollments > 0 
                ? (Double(prevPeriodCompletions) / Double(prevPeriodEnrollments)) * 100 
                : 0.0
            
            // Absolute Percentage Point Change
            let completionGrowth = currentRate - prevRate
            
            // Logic for "New" label if needed
            let completionGrowthLabel: String?
            if prevRate == 0 && currentRate > 0 {
                completionGrowthLabel = "New"
            } else {
                completionGrowthLabel = nil
            }
            
            stats = [
                AnalyticsStat(title: "Total Learners", value: "\(learnersCount)", growth: learnersGrowth, icon: "person.3.fill", growthLabel: learnersGrowthLabel),
                AnalyticsStat(title: "Total Educators", value: "\(educatorsCount)", growth: educatorsGrowth, icon: "graduationcap.fill", growthLabel: educatorsGrowthLabel),
                AnalyticsStat(title: "Total Courses", value: "\(coursesCount)", growth: coursesGrowth, icon: "book.closed.fill", growthLabel: coursesGrowthLabel),
                AnalyticsStat(title: "Completion Rate", value: "\(Int(currentRate))%", growth: completionGrowth, icon: "checkmark.seal.fill", growthLabel: completionGrowthLabel)
            ]
            
            print("✅ AdminAnalyticsViewModel: Completion Rate - Current: \(Int(currentRate))% (\(currentPeriodCompletions)/\(currentPeriodEnrollments)), Prev: \(Int(prevRate))% (\(prevPeriodCompletions)/\(prevPeriodEnrollments)), Growth: \(completionGrowth)")
            
        } catch {
            print("❌ AdminAnalyticsViewModel: Failed to fetch stats data")
            dump(error)
        }
    }
    
    // MARK: - Fetch Course Performance
    
    private func fetchCoursePerformance() async {
        print("📚 AdminAnalyticsViewModel: Fetching course performance")
        
        do {
            // Get all courses
            // Get all courses with optional filter
            var query = client
                .from("new_courses")
                .select()
            
            if let educator = filterEducator {
                query = query.eq("instructor_name_manual", value: educator)
            }
            
            let courses: [CourseModel] = try await query
                .limit(10)
                .execute()
                .value
            
            print("📚 AdminAnalyticsViewModel: Found \(courses.count) courses")
            
            var performanceData: [CoursePerformance] = []
            
            for course in courses {
                // Get enrollments for this course
                let totalEnrollments = try await client
                    .from("course_enrollments")
                    .select("*", head: true, count: .exact)
                    .eq("course_id", value: course.id.uuidString)
                    .execute()
                    .count ?? 0
                
                // Skip courses with no enrollments
                if totalEnrollments == 0 {
                    print("⏭️ Skipping course '\(course.title)' - no enrollments")
                    continue
                }
                
                // Get completed enrollments
                let completedEnrollments = try await client
                    .from("course_enrollments")
                    .select("*", head: true, count: .exact)
                    .eq("course_id", value: course.id.uuidString)
                    .gte("progress", value: 100)
                    .execute()
                    .count ?? 0
                
                // Get average quiz scores for this course
                let quizResults: [QuizResultData] = try await client
                    .from("quiz_results")
                    .select()
                    .eq("course_id", value: course.id.uuidString)
                    .execute()
                    .value
                
                let avgScore = quizResults.isEmpty ? 0 : quizResults.map { $0.score }.reduce(0, +) / quizResults.count
                
                let completionRate = totalEnrollments > 0 ? Double(completedEnrollments) / Double(totalEnrollments) : 0
                
                let colors: [Color] = [Color(hex: "#FFD700"), Color(hex: "#A8DAB5"), Color(hex: "#87CEEB"), Color(hex: "#FFB6C1"), Color(hex: "#DDA0DD")]
                let icons = ["paintpalette.fill", "terminal.fill", "chart.line.uptrend.xyaxis", "book.fill", "lightbulb.fill"]
                
                let performance = CoursePerformance(
                    name: course.title,
                    completionRate: completionRate,
                    avgScore: avgScore,
                    iconSystemName: icons[performanceData.count % icons.count],
                    color: colors[performanceData.count % colors.count]
                )
                
                print("✅ Course '\(course.title)': \(totalEnrollments) enrollments, \(Int(completionRate * 100))% completion, \(avgScore)% avg score")
                performanceData.append(performance)
            }
            
            

            coursePerformance = performanceData.sorted(by: { $0.completionRate > $1.completionRate }).prefix(5).map { $0 } // Top 5 courses sorted by completion rate
            
            print("✅ AdminAnalyticsViewModel: Course performance loaded for \(coursePerformance.count) courses")
            
        } catch {
            print("❌ AdminAnalyticsViewModel: Failed to fetch course performance")
            dump(error)
        }
    }
    
    // MARK: - Fetch Enrollment Trends
    
    private func fetchEnrollmentTrends() async {
        print("📅 AdminAnalyticsViewModel: Fetching enrollment trends")
        
        do {
            var enrollments: [EnrollmentData] = []
            
            // If filtering by educator, only get enrollments for their courses
            if let educator = filterEducator {
                // First, get all courses by this educator
                let courses: [CourseModel] = try await client
                    .from("new_courses")
                    .select()
                    .eq("instructor_name_manual", value: educator)
                    .execute()
                    .value
                
                let courseIds = courses.map { $0.id.uuidString }
                
                if !courseIds.isEmpty {
                    // Fetch enrollments for these specific courses
                    enrollments = try await client
                        .from("course_enrollments")
                        .select()
                        .in("course_id", values: courseIds)
                        .execute()
                        .value
                }
                // else: no courses by this educator, enrollments stays empty
            } else {
                // No filter: fetch all enrollments
                enrollments = try await client
                    .from("course_enrollments")
                    .select()
                    .execute()
                    .value
            }
            
            // Group by year-month to handle year transitions
            let calendar = Calendar.current
            var monthYearCounts: [String: Int] = [:]
            
            let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
            
            for enrollment in enrollments {
                guard let createdDate = enrollment.created_at else { continue }
                let month = calendar.component(.month, from: createdDate)
                let year = calendar.component(.year, from: createdDate)
                let key = "\(year)-\(month)"
                monthYearCounts[key, default: 0] += 1
            }
            
            // Create trends for last 6 months
            let currentDate = Date()
            var trends: [EnrollmentTrend] = []
            
            for i in 0..<6 {
                // Go back 5 months, then 4, 3, 2, 1, 0 (current month)
                guard let pastDate = calendar.date(byAdding: .month, value: -(5 - i), to: currentDate) else { continue }
                let month = calendar.component(.month, from: pastDate)
                let year = calendar.component(.year, from: pastDate)
                let monthName = months[month - 1]
                let key = "\(year)-\(month)"
                let count = monthYearCounts[key] ?? 0
                trends.append(EnrollmentTrend(month: monthName, value: Double(count)))
            }
            
            enrollmentTrends = trends
            
            print("✅ AdminAnalyticsViewModel: Enrollment trends loaded - \(enrollmentTrends.count) months - Educator filter: \(filterEducator ?? "All")")
            
        } catch {
            print("❌ AdminAnalyticsViewModel: Failed to fetch enrollment trends")
            dump(error)
        }
    }
    
    // MARK: - Fetch Regional Distribution
    
    private func fetchRegionalDistribution() async {
        print("🗺️ AdminAnalyticsViewModel: Fetching regional distribution")
        
        do {
            var userIds: [UUID] = []
            
            // If filtering by educator, only get learners enrolled in their courses
            if let educator = filterEducator {
                // First, get all courses by this educator
                let courses: [CourseModel] = try await client
                    .from("new_courses")
                    .select()
                    .eq("instructor_name_manual", value: educator)
                    .execute()
                    .value
                
                let courseIds = courses.map { $0.id.uuidString }
                
                if !courseIds.isEmpty {
                    // Get all enrollments for these courses
                    let enrollments: [EnrollmentData] = try await client
                        .from("course_enrollments")
                        .select()
                        .in("course_id", values: courseIds)
                        .execute()
                        .value
                    
                    // Extract unique user IDs
                    userIds = Array(Set(enrollments.map { $0.user_id }))
                }
                // else: no courses by this educator, userIds stays empty
            }
            
            var locations: [UserLocationData] = []
            
            if let educator = filterEducator {
                // Filter by specific user IDs
                if !userIds.isEmpty {
                    locations = try await client
                        .from("user_locations")
                        .select()
                        .eq("is_shared", value: true)
                        .in("user_id", values: userIds.map { $0.uuidString })
                        .execute()
                        .value
                }
            } else {
                // No filter: fetch all shared locations
                locations = try await client
                    .from("user_locations")
                    .select()
                    .eq("is_shared", value: true)
                    .execute()
                    .value
            }
            
            print("📍 Found \(locations.count) shared locations - Educator filter: \(filterEducator ?? "All")")
            
            // Group by region and count
            var regionGroups: [String: Int] = [:]
            
            for location in locations {
                let regionKey = location.region ?? "Unknown"
                regionGroups[regionKey, default: 0] += 1
            }
            
            // Convert to array and sort by count (descending)
            regionalDistribution = regionGroups.map { RegionalCount(region: $0.key, count: $0.value) }
                .sorted { $0.count > $1.count }
                .prefix(5) // Top 5 regions
                .map { $0 }
            
            print("✅ AdminAnalyticsViewModel: Regional distribution loaded - \(regionalDistribution.count) regions")
            
        } catch {
            print("❌ AdminAnalyticsViewModel: Failed to fetch regional distribution")
            dump(error)
        }
    }
    
    // MARK: - Filter Logic
    
    func applyFilters(educator: String?) async {
        print("🔍 AdminAnalyticsViewModel: Applying filters - Educator: \(educator ?? "All")")
        
        self.filterEducator = educator
        self.activeFilterEducator = educator
        
        isLoading = true
        
        // Reload data with filters
        await loadAnalyticsData()
        
        isLoading = false
    }
    
    func clearFilters() async {
        print("🔄 AdminAnalyticsViewModel: Clearing filters")
        
        self.filterEducator = nil
        self.activeFilterEducator = nil
        
        isLoading = true
        
        // Reload data without filters
        await loadAnalyticsData()
        
        isLoading = false
    }
}

// MARK: - Helper Models

struct QuizResultData: Codable {
    let id: UUID
    let user_id: UUID?
    let course_id: UUID
    let score: Int
    let created_at: Date?
}

struct EnrollmentData: Codable {
    let id: UUID
    let user_id: UUID
    let course_id: UUID
    let progress: Double
    let created_at: Date?
}

struct RegionalCount: Identifiable {
    let id = UUID()
    let region: String
    let count: Int
}
