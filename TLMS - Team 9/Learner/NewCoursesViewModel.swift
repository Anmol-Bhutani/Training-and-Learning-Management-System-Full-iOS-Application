

import Foundation
import Supabase
import Combine

@MainActor
final class NewCoursesViewModel: ObservableObject {
    
    @Published var userName: String = "User"
    @Published var userDepartment: String = "General"
    @Published var avatarUrl: String = ""
    @Published var courses: [CourseModel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Categorized courses for the UI segments
    @Published var topMatch: CourseModel?
    @Published var skillGaps: [CourseModel] = []
    @Published var trendingCourses: [CourseModel] = []
    @Published var enrolledCourseIds: Set<UUID> = []
    
    private var cancellables = Set<AnyCancellable>()
    private let client = SupabaseService.shared.client
    
    init() {
        NotificationCenter.default.publisher(for: Notification.Name("ReviewSubmitted"))
            .sink { [weak self] _ in
                Task { [weak self] in
                    await self?.fetchReviewStats()
                }
            }
            .store(in: &cancellables)
    }
    
    func fetchData() async {
        isLoading = true
        errorMessage = nil
        
        // Fetch data concurrently
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchProfile() }
            group.addTask { await self.fetchEnrollments() }
            group.addTask { 
                await self.fetchCourses()
                await self.fetchReviewStats()
            }
        }
        
        isLoading = false
    }
    
    private func fetchProfile() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            struct UserProfile: Decodable {
                let first_name: String
                let avatar_url: String?
                let department: String?
            }
            
            let profile: UserProfile = try await client
                .from("learnerprofiles")
                .select("first_name, avatar_url, department")
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            self.userName = profile.first_name
            self.userDepartment = profile.department ?? "General"
            if let avatar = profile.avatar_url, !avatar.isEmpty {
                self.avatarUrl = avatar + "?t=\(Date().timeIntervalSince1970)"
            }
            print("✅ NewCoursesViewModel: Fetched profile for \(self.userName)")
            
        } catch {
            print("⚠️ NewCoursesViewModel: Failed to fetch profile")
            dump(error)
        }
    }

    private func fetchEnrollments() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            struct Enrollment: Decodable {
                let course_id: UUID
            }
            
            let data: [Enrollment] = try await client
                .from("course_enrollments")
                .select("course_id")
                .eq("user_id", value: userID)
                .execute()
                .value
            
            self.enrolledCourseIds = Set(data.map { $0.course_id })
            print("✅ NewCoursesViewModel: Fetched \(self.enrolledCourseIds.count) enrollments")
        } catch {
            print("⚠️ NewCoursesViewModel: Failed to fetch enrollments")
            dump(error)
        }
    }
    
    private func fetchCourses() async {
        do {
            // Join query to get course data along with instructor names from learnerprofiles
            struct CourseJoin: Decodable {
                let first_name: String
                let last_name: String?
            }
            
            struct CourseWithInstructor: Decodable {
                let id: UUID
                let title: String
                let description: String?
                let instructor_id: UUID?
                let instructor_name_manual: String?
                let level: String
                let duration: String
                let category: String
                let thumbnail_url: String?
                let rating: Double
                let status: String
                let created_at: String?
                let learnerprofiles: CourseJoin? // Join field
            }
            
            let dbData: [CourseWithInstructor] = try await client
                .from("new_courses")
                .select("*, learnerprofiles(first_name, last_name)")
                .eq("status", value: "active")
                .order("created_at", ascending: false)
                .limit(50)
                .execute()
                .value
            
            // Map to CourseModel
            var dbCourses = dbData.map { item in
                var course = CourseModel(
                    id: item.id,
                    title: item.title,
                    description: item.description,
                    instructor_id: item.instructor_id,
                    instructor_name_manual: item.instructor_name_manual,
                    level: item.level,
                    duration: item.duration,
                    category: item.category,
                    thumbnail_url: item.thumbnail_url,
                    rating: item.rating,
                    review_count: 0,
                    match_percentage: 0,
                    status: item.status,
                    is_top_match: false,
                    created_at: nil
                )
                
                // Override instructor name with live data if available
                if let profile = item.learnerprofiles {
                    course.instructor_name_manual = "\(profile.first_name) \(profile.last_name ?? "")"
                }
                return course
            }
            
            // Filter out enrolled courses
            var availableCourses = dbCourses.filter { !enrolledCourseIds.contains($0.id) }
            
            // Apply dynamic match percentage based on department
            for i in 0..<availableCourses.count {
                availableCourses[i].match_percentage = calculateMatch(for: availableCourses[i])
            }
            
            if availableCourses.isEmpty {
                print("⚠️ NewCoursesViewModel: No available courses in database after filtering")
                self.courses = []
                self.topMatch = nil
                self.skillGaps = []
                self.trendingCourses = []
            } else {
                self.courses = availableCourses.sorted(by: { $0.match_percentage > $1.match_percentage })
                
                // Top match is now the one with best percentage
                self.topMatch = self.courses.first
                
                self.skillGaps = self.courses.filter { $0.category.lowercased().contains("skill") }
                self.trendingCourses = self.courses.filter { $0.rating >= 4.5 }
                
                // Fallbacks
                if self.skillGaps.isEmpty {
                    self.skillGaps = Array(self.courses.prefix(4))
                }
                if self.trendingCourses.isEmpty {
                    self.trendingCourses = self.courses.sorted(by: { $0.rating > $1.rating }).prefix(4).map { $0 }
                }
                
                print("✅ NewCoursesViewModel: Loaded \(availableCourses.count) available courses with dynamic matching")
            }
        } catch {
            print("⚠️ NewCoursesViewModel: Database fetch failed")
            dump(error)
            self.courses = []
            self.topMatch = nil
            self.skillGaps = []
            self.trendingCourses = []
        }
    }
    
    private func fetchReviewStats() async {
        guard !courses.isEmpty else { return }
        
        do {
            struct ReviewStat: Decodable {
                let course_id: UUID
                let rating: Int
            }
            
            let allReviews: [ReviewStat] = try await client
                .from("course_reviews")
                .select("course_id, rating")
                .execute()
                .value
            
            // Group by course_id
            var stats: [UUID: [Int]] = [:]
            for r in allReviews {
                stats[r.course_id, default: []].append(r.rating)
            }
            
            // Update courses with real data
            for i in 0..<courses.count {
                let id = courses[i].id
                if let ratings = stats[id], !ratings.isEmpty {
                    let sum = ratings.reduce(0, +)
                    courses[i].rating = Double(sum) / Double(ratings.count)
                    courses[i].review_count = ratings.count
                } else {
                    // Keep original rating but set count to 0 if no reviews yet
                    courses[i].review_count = 0
                }
            }
            
            // Verify: Sort by Rating (desc) then Review Count (desc)
            self.courses.sort {
                if $0.rating == $1.rating {
                    return ($0.review_count ?? 0) > ($1.review_count ?? 0)
                }
                return $0.rating > $1.rating
            }

            // Re-update categorized arrays
            // Update Top Match to be the highest rated course
            self.topMatch = self.courses.first
            
            // Update other filtered lists by matching IDs
            skillGaps = skillGaps.map { sg in courses.first(where: { $0.id == sg.id }) ?? sg }
            trendingCourses = trendingCourses.map { tc in courses.first(where: { $0.id == tc.id }) ?? tc }
            
            print("📊 NewCoursesVM: Aggregated reviews for \(stats.count) courses")
            
        } catch {
            print("⚠️ NewCoursesVM: Failed to fetch review stats")
            dump(error)
        }
    }
    
    private func calculateMatch(for course: CourseModel) -> Int {
        let category = course.category.lowercased()
        let dept = userDepartment.lowercased()
        
        let techFields = ["computer science", "information technology", "software engineering"]
        let techCourses = ["coding", "programming", "python", "ai", "machine learning", "data science", "web", "cloud", "software", "development", "cybersecurity"]
        
        let businessFields = ["business administration", "management"]
        let businessCourses = ["marketing", "finance", "leadership", "management", "entrepreneurship", "business"]
        
        let engineeringFields = ["electronics engineering", "electrical engineering", "mechanical engineering", "civil engineering"]
        let engineeringCourses = ["iot", "robotics", "circuits", "embedded", "signals", "engineering", "cad", "mechanics"]
        
        // Logical matching
        if techFields.contains(dept) && techCourses.contains(where: { category.contains($0) }) {
            return Int.random(in: 90...98)
        }
        
        if businessFields.contains(dept) && businessCourses.contains(where: { category.contains($0) }) {
            return Int.random(in: 90...98)
        }
        
        if engineeringFields.contains(dept) && engineeringCourses.contains(where: { category.contains($0) }) {
            return Int.random(in: 90...98)
        }
        
        // Related cross-discipline matching
        if techFields.contains(dept) && engineeringCourses.contains(where: { category.contains($0) }) {
            return Int.random(in: 70...85)
        }
        
        if businessFields.contains(dept) && techCourses.contains(where: { category.contains($0) }) {
            return Int.random(in: 60...75)
        }
        
        // Far field
        return Int.random(in: 40...60)
    }
}
