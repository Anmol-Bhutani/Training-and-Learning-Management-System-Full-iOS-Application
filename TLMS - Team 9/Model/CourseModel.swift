

import Foundation

struct CourseModel: Identifiable, Codable {
    let id: UUID
    var title: String
    var description: String?
    var instructor_id: UUID?
    var instructor_name_manual: String?
    var level: String
    var duration: String
    var category: String
    var thumbnail_url: String?
    var rating: Double
    var review_count: Int? = 0
    var match_percentage: Int
    var status: String
    var is_top_match: Bool
    let created_at: Date?
    
    enum CodingKeys: String, CodingKey {
        case id, title, description, instructor_id, instructor_name_manual, level, duration, category, thumbnail_url, rating, review_count, match_percentage, status, is_top_match, created_at
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        instructor_id = try container.decodeIfPresent(UUID.self, forKey: .instructor_id)
        instructor_name_manual = try container.decodeIfPresent(String.self, forKey: .instructor_name_manual)
        level = try container.decodeIfPresent(String.self, forKey: .level) ?? "Beginner"
        duration = try container.decodeIfPresent(String.self, forKey: .duration) ?? "0m"
        category = try container.decodeIfPresent(String.self, forKey: .category) ?? "General"
        thumbnail_url = try container.decodeIfPresent(String.self, forKey: .thumbnail_url)
        rating = try container.decodeIfPresent(Double.self, forKey: .rating) ?? 0.0
        review_count = try container.decodeIfPresent(Int.self, forKey: .review_count) ?? 0
        match_percentage = try container.decodeIfPresent(Int.self, forKey: .match_percentage) ?? 0
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "draft"
        is_top_match = try container.decodeIfPresent(Bool.self, forKey: .is_top_match) ?? false
        created_at = try container.decodeIfPresent(Date.self, forKey: .created_at)
    }
    
    // Default init for manual creation
    init(id: UUID = UUID(), title: String, description: String? = nil, instructor_id: UUID? = nil, instructor_name_manual: String? = nil, level: String = "Beginner", duration: String = "0m", category: String = "General", thumbnail_url: String? = nil, rating: Double = 0.0, review_count: Int? = 0, match_percentage: Int = 0, status: String = "draft", is_top_match: Bool = false, created_at: Date? = nil) {
        self.id = id
        self.title = title
        self.description = description
        self.instructor_id = instructor_id
        self.instructor_name_manual = instructor_name_manual
        self.level = level
        self.duration = duration
        self.category = category
        self.thumbnail_url = thumbnail_url
        self.rating = rating
        self.review_count = review_count
        self.match_percentage = match_percentage
        self.status = status
        self.is_top_match = is_top_match
        self.created_at = created_at
    }

    var instructorName: String {
        instructor_name_manual ?? "Unknown Instructor"
    }
}
