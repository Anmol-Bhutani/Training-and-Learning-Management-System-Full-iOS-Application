import Foundation

enum ContentType: String, CaseIterable, Identifiable {
    case video = "Video"
    case pdf = "PDF"
    case text = "Text"
    case ppt = "PPT"
    case quiz = "Quiz"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .video: return "play.rectangle.fill"
        case .pdf: return "doc.text.fill"
        case .text: return "text.alignleft"
        case .ppt: return "doc.richtext.fill"
        case .quiz: return "checklist"
        }
    }
}
