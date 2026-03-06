

import Foundation

struct LearnerStatsResponse: Decodable {
    let id: UUID
    let courses_enrolled: Int
    let hours_spent: Int
    let certifications_achieved: Int
    let overall_completion: Int?
    let ahead_courses: Int?
    let average_quiz_score: Int?
    let updated_at: Date?
}

