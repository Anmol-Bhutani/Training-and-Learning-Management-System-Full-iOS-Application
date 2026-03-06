
import Foundation

enum LessonType: String, Codable, CaseIterable {
    case video = "Video"
    case pdf = "PDF"
    case quiz = "Quiz"
    case text = "Text"
    case ppt = "PPT"
    
    var icon: String {
        switch self {
        case .video: return "play.circle.fill"
        case .pdf: return "doc.text.fill"
        case .quiz: return "checklist"
        case .text: return "text.alignleft"
        case .ppt: return "doc.presentation.fill"
        }
    }
    
    var dbValue: String {
        switch self {
        case .video: return "video"
        case .pdf: return "pdf"
        case .quiz: return "quiz"
        case .text: return "txt"
        case .ppt: return "ppt"
        }
    }
}

struct LessonModel: Identifiable, Codable {
    let id: UUID
    var courseId: UUID
    var moduleId: UUID
    var title: String
    var type: LessonType
    var info: String
    var subInfo: String
    var status: String
    var contentURL: String?
    var contentText: String?
    var fileURL: URL?
    var duration: String?
    var orderIndex: Int
    var isWeighted: Bool
    var quizId: UUID?
    let createdAt: Date?
    
    // MARK: - Coding Keys
    enum CodingKeys: String, CodingKey {
        case id
        case courseId = "course_id"
        case moduleId = "module_id"
        case title
        case type = "content_type"
        case info
        case subInfo = "sub_info"
        case status
        case contentURL = "content_url"
        case contentText = "content_text"
        case duration = "duration_minutes"
        case orderIndex = "order_index"
        case isWeighted = "is_weighted"
        case quizId = "quiz_id"
        case createdAt = "created_at"
    }
    
    // Additional keys for decoding only (fallback columns for text content)
    private enum DecodingKeys: String, CodingKey {
        case description
        case content
    }
    
    init(id: UUID = UUID(),
         courseId: UUID,
         moduleId: UUID = UUID(),
         title: String,
         type: LessonType,
         info: String,
         subInfo: String,
         status: String = "Published",
         contentURL: String? = nil,
         contentText: String? = nil,
         fileURL: URL? = nil,
         duration: String? = nil,
         orderIndex: Int = 0,
         isWeighted: Bool = false,
         quizId: UUID? = nil,
         createdAt: Date? = nil) {
        self.id = id
        self.courseId = courseId
        self.moduleId = moduleId
        self.title = title
        self.type = type
        self.info = info
        self.subInfo = subInfo
        self.status = status
        self.contentURL = contentURL
        self.contentText = contentText
        self.fileURL = fileURL
        self.duration = duration
        self.orderIndex = orderIndex
        self.isWeighted = isWeighted
        self.quizId = quizId
        self.createdAt = createdAt
    }
    
    // MARK: - Custom Decoder
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(UUID.self, forKey: .id)
        courseId = try container.decodeIfPresent(UUID.self, forKey: .courseId) ?? UUID()
        moduleId = try container.decodeIfPresent(UUID.self, forKey: .moduleId) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        
        // Decode type (handle case mismatch and abbreviations)
        if let typeString = try? container.decode(String.self, forKey: .type) {
            let lowercased = typeString.lowercased()
            // Explicit mapping for database values
            switch lowercased {
            case "txt", "text":
                type = .text
            case "video":
                type = .video
            case "pdf":
                type = .pdf
            case "ppt":
                type = .ppt
            case "quiz":
                type = .quiz
            default:
                // Fallback to case-insensitive matching
                if let matchedType = LessonType.allCases.first(where: { $0.rawValue.lowercased() == lowercased }) {
                    type = matchedType
                } else {
                    type = .text // Default fallback
                    print("⚠️ LessonModel: Unknown content_type '\(typeString)', defaulting to .text")
                }
            }
            print("📗 LessonModel: Decoded type '\(typeString)' -> \(type)")
        } else {
            type = .text
        }
        
        info = try container.decodeIfPresent(String.self, forKey: .info) ?? ""
        subInfo = try container.decodeIfPresent(String.self, forKey: .subInfo) ?? ""
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "Published"
        contentURL = try container.decodeIfPresent(String.self, forKey: .contentURL)
        
        // Try to decode content text from multiple possible column names
        if let text = try? container.decodeIfPresent(String.self, forKey: .contentText), !text.isEmpty {
            contentText = text
            print("📝 LessonModel: Loaded contentText from 'content_text' column")
        } else {
            // Try fallback columns using DecodingKeys
            let fallbackContainer = try? decoder.container(keyedBy: DecodingKeys.self)
            if let desc = try? fallbackContainer?.decodeIfPresent(String.self, forKey: .description), !desc.isEmpty {
                contentText = desc
                print("📝 LessonModel: Loaded contentText from 'description' column")
            } else if let cont = try? fallbackContainer?.decodeIfPresent(String.self, forKey: .content), !cont.isEmpty {
                contentText = cont
                print("📝 LessonModel: Loaded contentText from 'content' column")
            } else {
                contentText = nil
                print("⚠️ LessonModel: No text content found for lesson")
            }
        }
        
        // Decode duration (Int, Double or String -> String)
        if let minutes = try? container.decode(Int.self, forKey: .duration) {
            duration = "\(minutes) min"
        } else if let minutesDouble = try? container.decode(Double.self, forKey: .duration) {
            duration = "\(Int(minutesDouble)) min"
        } else {
            duration = try container.decodeIfPresent(String.self, forKey: .duration)
        }
        
        orderIndex = try container.decodeIfPresent(Int.self, forKey: .orderIndex) ?? 0
        isWeighted = try container.decodeIfPresent(Bool.self, forKey: .isWeighted) ?? false
        quizId = try container.decodeIfPresent(UUID.self, forKey: .quizId)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        fileURL = nil
    }
}
