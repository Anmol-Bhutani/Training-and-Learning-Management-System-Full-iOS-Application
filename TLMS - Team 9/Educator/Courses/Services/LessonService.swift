

import Foundation
import Supabase

final class LessonService {
    static let shared = LessonService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Fetch Lessons
    
    func fetchLessons(moduleId: UUID) async throws -> [LessonModel] {
        print("🔍 LessonService: Fetching lessons for moduleId: \(moduleId)")
        let response: [LessonModel] = try await client
            .from("lessons")
            .select()
            .eq("module_id", value: moduleId)
            .order("order_index", ascending: true)
            .execute()
            .value
        
        print("✅ LessonService: Fetched \(response.count) lessons for module")
        return response
    }
    
    func fetchLessons(courseId: UUID) async throws -> [LessonModel] {
        let response: [LessonModel] = try await client
            .from("lessons")
            .select()
            .eq("course_id", value: courseId)
            .execute()
            .value
        
        return response
    }
    
    // MARK: - Create Lesson
    
    func createLesson(_ lesson: LessonModel) async throws -> LessonModel {
        print("Creating lesson with title: \(lesson.title) and type: \(lesson.type.rawValue)")
        struct LessonInsertPayload: Encodable {
            let id: UUID
            let course_id: UUID
            let module_id: UUID
            let title: String
            let content_type: String // Mapped from type.rawValue
            let content_url: String?
            let duration_minutes: Int // Mapped from duration string
            let order_index: Int
            let quiz_id: UUID?
            // Removed: info, sub_info, status, is_weighted (not in DB)
            let created_at: Date?
        }
        
        // Helper to parse "12 min" -> 12
        let durationInt: Int = {
            guard let d = lesson.duration else { return 0 }
            let digits = d.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            return Int(digits) ?? 0
        }()
        
        let payload = LessonInsertPayload(
            id: lesson.id,
            course_id: lesson.courseId,
            module_id: lesson.moduleId,
            title: lesson.title,
            content_type: lesson.type.dbValue, // Use dbValue for consistency ('txt', 'video', etc.)
            content_url: lesson.contentURL,
            duration_minutes: durationInt,
            order_index: lesson.orderIndex,
            quiz_id: lesson.type == .quiz ? lesson.quizId : nil,
            created_at: lesson.createdAt
        )
        
        print("Payload for lesson creation: \(payload)")
        let response: [LessonModel] = try await client
            .from("lessons")
            .insert(payload)
            .select()
            .execute()
            .value
        print("Lesson created successfully with ID: \(response.first?.id.uuidString ?? "Unknown")")
            
        guard let createdLesson = response.first else {
            throw NSError(domain: "LessonService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to create lesson"])
        }
        
        // Sync course duration
        Task {
            try? await syncCourseDuration(courseId: lesson.courseId)
        }
        
        return createdLesson
    }
    
    // MARK: - Update Lesson
    
    func updateLesson(_ lesson: LessonModel) async throws {
        struct LessonUpdatePayload: Encodable {
            let title: String
            let content_type: String
            let content_url: String?
            let duration_minutes: Int
            let order_index: Int
            let quiz_id: UUID?
        }
        
        let durationInt: Int = {
            guard let d = lesson.duration else { return 0 }
            let digits = d.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            return Int(digits) ?? 0
        }()
        
        let payload = LessonUpdatePayload(
            title: lesson.title,
            content_type: lesson.type.dbValue, // Use dbValue for consistency
            content_url: lesson.contentURL,
            duration_minutes: durationInt,
            order_index: lesson.orderIndex,
            quiz_id: lesson.type == .quiz ? lesson.quizId : nil
        )
        
        try await client
            .from("lessons")
            .update(payload)
            .eq("id", value: lesson.id)
            .execute()
            
        // Sync course duration
        Task {
            try? await syncCourseDuration(courseId: lesson.courseId)
        }
    }
    
    // MARK: - Delete Lesson
    
    func deleteLesson(id: UUID, courseId: UUID) async throws {
        try await client
            .from("lessons")
            .delete()
            .eq("id", value: id)
            .execute()
            
        // Sync course duration
        Task {
            try? await syncCourseDuration(courseId: courseId)
        }
    }
    
    // MARK: - Sync Logic
    
    // MARK: - Download Content
    
    func downloadPDF(path: String) async throws -> Data {
        print("🔍 LessonService: Downloading PDF from path: [\(path)]")
        do {
            let data = try await client.storage
                .from("course-content")
                .download(path: path)
            print("✅ LessonService: Downloaded \(data.count) bytes")
            return data
        } catch {
            print("❌ LessonService: Download failed for bucket 'course-content' and path '\(path)': \(error.localizedDescription)")
            
            // Helpful debug info: List all buckets the client can see
            Task {
                do {
                    let buckets = try await client.storage.listBuckets()
                    print("🔍 LessonService: Available buckets for this client: \(buckets.map { "\($0.id) (\($0.name))" }.joined(separator: ", "))")
                } catch {
                    print("❌ LessonService: Could not even list buckets: \(error.localizedDescription)")
                }
            }
            throw error
        }
    }
    
    private func syncCourseDuration(courseId: UUID) async throws {
        print("🔄 Syncing total duration for course: \(courseId)")
        
        // 1. Fetch all lessons for this course
        let lessons: [LessonModel] = try await fetchLessons(courseId: courseId)
        
        // 2. Sum up duration_minutes
        // Note: LessonModel.duration is a String like "12 min". We need the Int.
        // During decode, we populate duration with String.
        // Let's use a helper to get Int.
        let totalMinutes = lessons.reduce(0) { sum, lesson in
            let digits = (lesson.duration ?? "0").components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            return sum + (Int(digits) ?? 0)
        }
        
        // 3. Format total (e.g., 75 -> "1h 15m")
        let formattedTotal: String
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let minutes = totalMinutes % 60
            formattedTotal = minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        } else {
            formattedTotal = "\(totalMinutes) min"
        }
        
        print("📊 Total duration calculated: \(totalMinutes) mins -> \(formattedTotal)")
        
        // 4. Update Course record
        try await client
            .from("new_courses")
            .update(["duration": formattedTotal])
            .eq("id", value: courseId)
            .execute()
    }
    
    // MARK: - Upload Content
    
    func uploadContent(lessonId: UUID, fileURL: URL) async throws -> String {
        let fileName = "\(lessonId.uuidString)/\(fileURL.lastPathComponent)"
        
        // Determine mime type (simple check)
        let fileExtension = fileURL.pathExtension.lowercased()
        let contentType: String
        switch fileExtension {
        case "pdf": contentType = "application/pdf"
        case "mp4", "mov": contentType = "video/mp4"
        case "txt": contentType = "text/plain"
        case "ppt", "pptx": contentType = "application/vnd.ms-powerpoint"
        default: contentType = "application/octet-stream"
        }
        
        // Read data
        let data = try Data(contentsOf: fileURL)
        let fileOptions = FileOptions(contentType: contentType)
        
        try await client.storage
            .from("course-content")
            .upload(path: fileName, file: data, options: fileOptions)
            
        let publicURL = try client.storage
            .from("course-content")
            .getPublicURL(path: fileName)
            
        return publicURL.absoluteString
    }
}
