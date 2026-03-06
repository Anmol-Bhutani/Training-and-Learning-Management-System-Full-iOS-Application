
import Foundation
import Combine

struct ModuleModel: Identifiable, Codable {
    let id: UUID
    var courseId: UUID
    var title: String
    var objective: String
    var number: Int
    var orderIndex: Int
    var status: String // "Draft", "Published"
    var lessonCount: Int
    var duration: String
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case courseId = "course_id"
        case title
        case objective = "description" // Map objective to DB column 'description'
        case orderIndex = "order_index"
        case createdAt = "created_at"
        // Fields below are NOT in DB, but we keep them in struct for UI
        case number
        case status
        case lessonCount = "lesson_count"
        case duration
    }
    
    init(id: UUID = UUID(),
         courseId: UUID,
         title: String,
         objective: String,
         number: Int,
         orderIndex: Int = 0,
         status: String = "Draft",
         lessonCount: Int = 0,
         duration: String = "0 min",
         createdAt: Date? = nil) {
        self.id = id
        self.courseId = courseId
        self.title = title
        self.objective = objective
        self.number = number
        self.orderIndex = orderIndex
        self.status = status
        self.lessonCount = lessonCount
        self.duration = duration
        self.createdAt = createdAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        courseId = try container.decode(UUID.self, forKey: .courseId)
        title = try container.decode(String.self, forKey: .title)
        objective = try container.decodeIfPresent(String.self, forKey: .objective) ?? ""
        orderIndex = try container.decodeIfPresent(Int.self, forKey: .orderIndex) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        
        // Handle fields missing from DB
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "Published"
        lessonCount = try container.decodeIfPresent(Int.self, forKey: .lessonCount) ?? 0
        duration = try container.decodeIfPresent(String.self, forKey: .duration) ?? "0 min"
        
        // Compute number if missing
        if let num = try container.decodeIfPresent(Int.self, forKey: .number) {
            number = num
        } else {
            number = orderIndex + 1
        }
    }
}
