import SwiftUI
import Combine
import Supabase

@MainActor
class AnalyticsFilterViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    // MARK: - Published Properties
    @Published var selectedEducator: String? = nil
    @Published var educators: [String] = []
    @Published var isLoading = false
    
    init() {
        Task {
            await loadFilterOptions()
        }
    }
    
    // MARK: - Load Data from Backend
    
    func loadFilterOptions() async {
        print("🔍 AnalyticsFilterViewModel: Loading filter options from backend")
        isLoading = true
        
        await fetchEducators()
        
        isLoading = false
        print("✅ AnalyticsFilterViewModel: Filter options loaded")
    }
    
    private func fetchEducators() async {
        do {
            struct CourseData: Codable {
                let instructor_name_manual: String?
            }
            
            // Fetch all courses with instructor names
            let courses: [CourseData] = try await client
                .from("new_courses")
                .select("instructor_name_manual")
                .execute()
                .value
            
            print("📚 Fetched \(courses.count) courses from backend")
            
            // Get unique instructor names (excluding null/empty)
            let uniqueNames = Set(courses.compactMap { course -> String? in
                guard let name = course.instructor_name_manual?.trimmingCharacters(in: .whitespaces),
                      !name.isEmpty else {
                    return nil
                }
                return name
            })
            
            print("👥 Found \(uniqueNames.count) unique instructors")
            
            // Sort and populate
            self.educators = Array(uniqueNames).sorted()
            
            print("✅ AnalyticsFilterViewModel: Loaded \(educators.count) educators from backend")
            print("📋 Educators: \(educators)")
            
        } catch {
            print("❌ AnalyticsFilterViewModel: Failed to fetch educators")
            dump(error)
            educators = []
        }
    }
    
    // MARK: - Actions
    
    func resetFilters() {
        selectedEducator = nil
    }
    
    func applyFilters(completion: @escaping (String?) -> Void) {
        completion(selectedEducator)
    }
}
