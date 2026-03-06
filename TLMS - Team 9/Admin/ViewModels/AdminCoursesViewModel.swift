import Foundation
import Supabase
import Combine

// MARK: - Course Model
struct AdminCourseModel: Identifiable, Decodable {
    let id: UUID
    let title: String
    let description: String?
    let instructorId: UUID
    let instructorName: String
    let status: String  // "active", "pending", "archived", "suspended", "rejected"
    let createdAt: String
    // Added fields for UI compatibility, defaulting if needed
    var category: String = "Uncategorized"
    var level: String = "Beginner"
    var learnerCount: Int = 0
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case instructorId = "instructor_id"
        case instructorName = "instructor_name"
        case status
        case createdAt = "created_at"
        case category
        case level
    }
    
    // Custom init for manual creation
    init(id: UUID, title: String, description: String?, instructorId: UUID, instructorName: String, status: String, createdAt: String, category: String = "Uncategorized", level: String = "Beginner", learnerCount: Int = 0) {
        self.id = id
        self.title = title
        self.description = description
        self.instructorId = instructorId
        self.instructorName = instructorName
        self.status = status
        self.createdAt = createdAt
        self.category = category
        self.level = level
        self.learnerCount = learnerCount
    }
}

@MainActor
class AdminCoursesViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var courses: [AdminCourseModel] = []
    @Published var modules: [ModuleModel] = []
    @Published var lessonsByModule: [UUID: [LessonModel]] = [:]
    @Published var isLoading = false
    @Published var isLoadingCurriculum = false
    @Published var errorMessage: String?
    
    func fetchCourses() async {
        print("📚 AdminCoursesViewModel: Fetching courses from database")
        isLoading = true
        errorMessage = nil
        
        do {
            // Fetch courses with instructor names via join
            struct CourseResponse: Decodable {
                let id: UUID
                let title: String
                let description: String?
                let instructor_id: UUID
                let status: String
                let created_at: String
                // Helper fields if DB has them, otherwise we ignore or default
                let category: String?
                let level: String?
            }
            
            let coursesData: [CourseResponse] = try await client
                .from("new_courses")
                .select("id, title, description, instructor_id, status, created_at") // Select relevant columns
                .order("created_at", ascending: false)
                .execute()
                .value
            
            print("✅ AdminCoursesViewModel: Fetched \(coursesData.count) courses")
            
            // Fetch instructor names
            var coursesWithNames: [AdminCourseModel] = []
            for courseData in coursesData {
                let instructorName = await fetchInstructorName(id: courseData.instructor_id)
                let learnerCount = (try? await CourseService.shared.getEnrollmentCount(courseId: courseData.id)) ?? 0
                
                coursesWithNames.append(AdminCourseModel(
                    id: courseData.id,
                    title: courseData.title,
                    description: courseData.description,
                    instructorId: courseData.instructor_id,
                    instructorName: instructorName,
                    status: courseData.status,
                    createdAt: courseData.created_at,
                    category: courseData.category ?? "General",
                    level: courseData.level ?? "Beginner",
                    learnerCount: learnerCount
                ))
            }
            
            courses = coursesWithNames
            print("✅ AdminCoursesViewModel: Loaded \(courses.count) courses with instructor names")
            
        } catch {
            print("❌ AdminCoursesViewModel: Failed to fetch courses")
            dump(error)
            errorMessage = "Failed to load courses"
            courses = []
        }
        
        isLoading = false
    }
    
    private func fetchInstructorName(id: UUID) async -> String {
        do {
            struct Instructor: Decodable {
                let first_name: String
                let last_name: String
            }
            
            let instructors: [Instructor] = try await client
                .from("learnerprofiles")
                .select("first_name, last_name")
                .eq("id", value: id)
                .execute()
                .value
            
            if let instructor = instructors.first {
                return "\(instructor.first_name) \(instructor.last_name)"
            }
            return "Unknown Instructor"
            
        } catch {
            print("⚠️ AdminCoursesViewModel: Could not fetch instructor name for \(id)")
            return "Unknown Instructor"
        }
    }
    
    // MARK: - Curriculum Fetching
    
    func fetchCurriculum(courseId: UUID) async {
        print("📚 AdminCoursesViewModel: Fetching curriculum for course: \(courseId)")
        isLoadingCurriculum = true
        
        do {
            // 1. Fetch Modules
            let fetchedModules = try await ModuleService.shared.fetchModules(courseId: courseId)
            self.modules = fetchedModules
            
            // 2. Fetch Lessons for each module
            var lessonsMap: [UUID: [LessonModel]] = [:]
            for module in fetchedModules {
                let lessons = try await LessonService.shared.fetchLessons(moduleId: module.id)
                lessonsMap[module.id] = lessons
            }
            self.lessonsByModule = lessonsMap
            
            print("✅ AdminCoursesViewModel: Curriculum loaded (\(fetchedModules.count) modules)")
        } catch {
            print("❌ AdminCoursesViewModel: Failed to fetch curriculum")
            dump(error)
        }
        
        isLoadingCurriculum = false
    }
    
    // MARK: - Local Updates for Optimistic UI
    
    func approveCourseLocal(_ course: AdminCourseModel) {
        updateLocalStatus(id: course.id, status: "active")
    }
    
    func rejectCourseLocal(_ course: AdminCourseModel) {
        updateLocalStatus(id: course.id, status: "rejected")
    }
    
    func suspendCourseLocal(_ course: AdminCourseModel) {
        updateLocalStatus(id: course.id, status: "suspended")
    }
    
    func archiveCourseLocal(_ course: AdminCourseModel) {
        updateLocalStatus(id: course.id, status: "archived")
    }
    
    private func updateLocalStatus(id: UUID, status: String) {
        if let idx = courses.firstIndex(where: { $0.id == id }) {
            let updatedCourse = courses[idx]
            courses[idx] = AdminCourseModel(
                id: updatedCourse.id,
                title: updatedCourse.title,
                description: updatedCourse.description,
                instructorId: updatedCourse.instructorId,
                instructorName: updatedCourse.instructorName,
                status: status,
                createdAt: updatedCourse.createdAt,
                category: updatedCourse.category,
                level: updatedCourse.level
            )
        }
    }
    
    // MARK: - Async Actions
    
    func approveCourse(id: UUID) async -> Bool {
        print("✅ AdminCoursesViewModel: Approving course \(id)")
        return await updateCourseStatus(id: id, status: "active")
    }
    
    func rejectCourse(id: UUID) async -> Bool {
        print("❌ AdminCoursesViewModel: Rejecting course \(id)")
        return await updateCourseStatus(id: id, status: "rejected")
    }
    
    func suspendCourse(id: UUID) async -> Bool {
        print("⏸️ AdminCoursesViewModel: Suspending course \(id)")
        return await updateCourseStatus(id: id, status: "suspended")
    }
    
    func archiveCourse(id: UUID) async -> Bool {
        print("📁 AdminCoursesViewModel: Archiving course \(id)")
        return await updateCourseStatus(id: id, status: "archived")
    }
    
    private func updateCourseStatus(id: UUID, status: String) async -> Bool {
        do {
            struct StatusUpdate: Encodable {
                let status: String
            }
            
            try await client
                .from("new_courses")
                .update(StatusUpdate(status: status))
                .eq("id", value: id)
                .execute()
            
            print("✅ AdminCoursesViewModel: Course status updated to \(status)")
            await fetchCourses() // Refresh to ensure sync
            return true
            
        } catch {
            print("❌ AdminCoursesViewModel: Failed to update status to \(status)")
            dump(error)
            return false
        }
    }
}
