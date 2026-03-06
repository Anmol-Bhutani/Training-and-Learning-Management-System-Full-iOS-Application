

import Foundation

struct CourseReview: Identifiable, Codable {
    let id: UUID
    let user_id: UUID
    let course_id: UUID
    let rating: Int
    let review_text: String?
    let created_at: Date?
    let updated_at: Date?
    
    // Joined field for display
    var user_profiles: UserProfileSummary?
    
    struct UserProfileSummary: Codable {
        let full_name: String
        let avatar_url: String?
    }
    
    var reviewerName: String {
        user_profiles?.full_name ?? "Anonymous Learner"
    }
}
