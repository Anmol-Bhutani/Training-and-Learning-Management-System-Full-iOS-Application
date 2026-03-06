
import Foundation
import Supabase

final class CourseService {
    static let shared = CourseService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Fetch Courses
    
    func fetchEducatorCourses(educatorId: UUID) async throws -> [CourseModel] {
        let response: [CourseModel] = try await client
            .from("new_courses")
            .select() // Select all fields
            .eq("instructor_id", value: educatorId)
            .order("created_at", ascending: false)
            .execute()
            .value
        
        return response
    }
    
    // MARK: - Create Course
    
    func createCourse(_ course: CourseModel) async throws -> CourseModel {
        struct CourseInsertPayload: Encodable {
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
            let match_percentage: Int
            let status: String
            let is_top_match: Bool
            let created_at: Date?
        }
        
        let payload = CourseInsertPayload(
            id: course.id,
            title: course.title,
            description: course.description,
            instructor_id: course.instructor_id,
            instructor_name_manual: course.instructor_name_manual,
            level: course.level,
            duration: course.duration,
            category: course.category,
            thumbnail_url: course.thumbnail_url,
            rating: course.rating,
            match_percentage: course.match_percentage,
            status: course.status,
            is_top_match: course.is_top_match,
            created_at: course.created_at
        )
        
        do {
            print("📝 Attempting to insert course: \(course.title)")
            // Insert without selecting back to avoid parse errors
            _ = try await client
                .from("new_courses")
                .insert(payload)
                .execute()
            
            print("✅ Course inserted successfully!")
            // Return the original course since insert was successful
            return course
        } catch let error as NSError {
            print("❌ Insert failed with error:")
            print("  Domain: \(error.domain)")
            print("  Code: \(error.code)")
            print("  Description: \(error.localizedDescription)")
            print("  UserInfo: \(error.userInfo)")
            throw NSError(domain: "CourseService", code: error.code, 
                         userInfo: [NSLocalizedDescriptionKey: "Database error: \(error.localizedDescription)"])
        }
    }
    
    // MARK: - Update Course
    
    func updateCourse(_ course: CourseModel) async throws {
        try await client
            .from("new_courses")
            .update(course)
            .eq("id", value: course.id)
            .execute()
    }
    
    // MARK: - Delete Course
    
    func deleteCourse(id: UUID) async throws {
        try await client
            .from("new_courses")
            .delete()
            .eq("id", value: id)
            .execute()
    }
    
    func updateCourseStatus(id: UUID, status: String) async throws {
        struct StatusUpdate: Encodable {
            let status: String
        }
        
        try await client
            .from("new_courses")
            .update(StatusUpdate(status: status))
            .eq("id", value: id)
            .execute()
    }
    
    // MARK: - Upload Thumbnail
    
    func uploadThumbnail(courseId: UUID, imageData: Data) async throws -> String {
        let fileName = "\(courseId.uuidString).jpg"
        let fileOptions = FileOptions(contentType: "image/jpeg")
        
        try await client.storage
            .from("course-thumbnails")
            .upload(path: fileName, file: imageData, options: fileOptions)
            
        let publicURL = try client.storage
            .from("course-thumbnails")
            .getPublicURL(path: fileName)
            
        return publicURL.absoluteString
    }
    
    // MARK: - Enrollment Count
    
    func getEnrollmentCount(courseId: UUID) async throws -> Int {
        let response = try await client
            .from("course_enrollments")
            .select("id", head: true, count: .exact)
            .eq("course_id", value: courseId)
            .execute()
        
        return response.count ?? 0
    }
}
