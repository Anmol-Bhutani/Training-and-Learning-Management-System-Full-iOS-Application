

import Foundation
import Combine
import Supabase

@MainActor
final class NewCoursesSearchViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var recentSearches: [String] = ["Data Science", "Python 101", "UX Design"]
    @Published var sortOption: String = "Relevance"
    @Published var selectedLevel: String = "All"
    @Published var selectedCategory: String = "All"
    @Published var allCourses: [CourseModel] = []
    @Published var isLoading = false
    
    private var cancellables = Set<AnyCancellable>()
    private let client = SupabaseService.shared.client
    
    let levels = ["All", "Beginner", "Intermediate", "Advanced"]
    var categories: [String] {
        var cats = Array(Set(allCourses.map { $0.category })).sorted()
        cats.insert("All", at: 0)
        return cats
    }
    
    init() {
        Task {
            await fetchCourses()
            await fetchReviewStats()
        }
        
        NotificationCenter.default.publisher(for: Notification.Name("ReviewSubmitted"))
            .sink { [weak self] _ in
                Task { [weak self] in
                    await self?.fetchReviewStats()
                }
            }
            .store(in: &cancellables)
    }
    
    func fetchCourses() async {
        isLoading = true
        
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
                let learnerprofiles: CourseJoin?
            }
            
            let dbData: [CourseWithInstructor] = try await client
                .from("new_courses")
                .select("*, learnerprofiles(first_name, last_name)")
                .eq("status", value: "active")
                .order("created_at", ascending: false)
                .execute()
                .value
            
            // Map to CourseModel
            self.allCourses = dbData.map { item in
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
                    match_percentage: Int.random(in: 85...95), // Initial fallback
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
            
            print("✅ SearchVM: Loaded \(dbData.count) courses with dynamic instructor names")
            
        } catch {
            print("⚠️ SearchVM: Database fetch failed")
            dump(error)
            self.allCourses = []
        }
        
        isLoading = false
    }
    
    private func fetchReviewStats() async {
        guard !allCourses.isEmpty else { return }
        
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
            for i in 0..<allCourses.count {
                let id = allCourses[i].id
                if let ratings = stats[id], !ratings.isEmpty {
                    let sum = ratings.reduce(0, +)
                    allCourses[i].rating = Double(sum) / Double(ratings.count)
                    allCourses[i].review_count = ratings.count
                } else {
                    allCourses[i].review_count = 0
                }
            }
            
            print("📊 SearchVM: Aggregated reviews for \(stats.count) courses")
            
        } catch {
            print("⚠️ SearchVM: Failed to fetch review stats")
            dump(error)
        }
    }
    
    var filteredCourses: [CourseModel] {
        var results = allCourses.map { course -> CourseModel in
            var c = course
            c.match_percentage = calculateMatchScore(for: course, query: searchText)
            c.is_top_match = c.match_percentage >= 95
            return c
        }.filter { course in
            let matchesSearch = searchText.isEmpty || 
                               course.title.localizedCaseInsensitiveContains(searchText) ||
                               course.instructorName.localizedCaseInsensitiveContains(searchText) ||
                               course.category.localizedCaseInsensitiveContains(searchText) ||
                               course.level.localizedCaseInsensitiveContains(searchText)
            
            let matchesLevel = selectedLevel == "All" || course.level == selectedLevel
            let matchesCategory = selectedCategory == "All" || course.category == selectedCategory
            
            return matchesSearch && matchesLevel && matchesCategory
        }
        
        // Sorting
        switch sortOption {
        case "Rating":
            results.sort { $0.rating > $1.rating }
        case "Duration":
            results.sort { $0.duration > $1.duration }
        default: // Relevance
            results.sort { $0.match_percentage > $1.match_percentage }
        }
        
        return results
    }
    
    var topMatch: CourseModel? {
        filteredCourses.first(where: { $0.is_top_match }) ?? filteredCourses.first
    }
    
    var otherCourses: [CourseModel] {
        if let top = topMatch {
            return filteredCourses.filter { $0.id != top.id }
        }
        return filteredCourses
    }
    
    var relatedCategories: [String] {
        let categories = Set(filteredCourses.map { $0.category })
        return Array(categories.prefix(3))
    }
    
    var resultsCount: Int {
        filteredCourses.count
    }
    
    func clearSearch() {
        searchText = ""
    }
    
    func addToRecentSearches(_ query: String) {
        if !query.isEmpty && !recentSearches.contains(query) {
            recentSearches.insert(query, at: 0)
            if recentSearches.count > 5 {
                recentSearches = Array(recentSearches.prefix(5))
            }
        }
    }
    
    private func calculateMatchScore(for course: CourseModel, query: String) -> Int {
        if query.isEmpty { return Int.random(in: 85...98) }
        
        let queryLower = query.lowercased()
        let titleLower = course.title.lowercased()
        let instructorLower = course.instructorName.lowercased()
        let categoryLower = course.category.lowercased()
        
        if titleLower.contains(queryLower) { return 100 }
        
        var score = 0
        let words = queryLower.split(separator: " ")
        for word in words {
            if titleLower.contains(word) { score += 40 }
            if instructorLower.contains(word) { score += 20 }
            if categoryLower.contains(word) { score += 10 }
        }
        
        return min(99, max(40, score))
    }
    
    // MARK: - Mock Data (Fallback)
    private func getMockCourses() -> [CourseModel] {
        [
            CourseModel(
                id: UUID(),
                title: "Advanced Machine Learning",
                description: "Deep dive into regression, classification, and clustering.",
                instructor_id: nil,
                instructor_name_manual: "Prof. Andrew Ng • Stanford University",
                level: "Advanced",
                duration: "32h total",
                category: "Machine Learning",
                thumbnail_url: nil,
                rating: 4.9,
                match_percentage: 98,
                status: "active",
                is_top_match: true,
                created_at: nil
            ),
            CourseModel(
                id: UUID(),
                title: "Python for Data Science",
                description: "Learn NumPy, Pandas, Matplotlib, and more.",
                instructor_id: nil,
                instructor_name_manual: "Jose Portilla",
                level: "Beginner",
                duration: "22h total",
                category: "Machine Learning",
                thumbnail_url: nil,
                rating: 4.7,
                match_percentage: 92,
                status: "active",
                is_top_match: false,
                created_at: nil
            ),
            CourseModel(
                id: UUID(),
                title: "UX Design Fundamentals",
                description: "Design beautiful products.",
                instructor_id: nil,
                instructor_name_manual: "Design Institute",
                level: "Beginner",
                duration: "16h total",
                category: "UX Design",
                thumbnail_url: nil,
                rating: 4.8,
                match_percentage: 82,
                status: "active",
                is_top_match: false,
                created_at: nil
            )
        ]
    }
}
