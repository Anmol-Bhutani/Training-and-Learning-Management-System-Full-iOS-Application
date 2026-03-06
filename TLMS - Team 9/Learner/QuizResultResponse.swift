

import Foundation

struct QuizResultResponse: Decodable {
    let id: UUID
    let learner_id: UUID?
    let quiz_id: UUID?
    let quiz_title: String?
    let date_taken: Date? // Made optional (decode timestamptz)
    let score: Int?         // Made optional
    let correct_answers: Int?
    let incorrect_answers: Int?
    let total_questions: Int?
    let time_spent_seconds: Int?
    let created_at: Date?
    let quizzes: QuizTitleResponse?
    
    struct QuizTitleResponse: Decodable {
        let title: String?
    }
}

