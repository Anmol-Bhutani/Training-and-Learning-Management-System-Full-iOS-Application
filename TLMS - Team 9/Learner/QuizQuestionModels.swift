
import Foundation

// MARK: - Database Response Models

struct QuizQuestionResponse: Decodable {
    let id: UUID
    let quiz_result_id: UUID
    let question_number: Int
    let question_text: String
    let is_correct: Bool
    let time_spent_seconds: Int?
}

struct QuizAnswerResponse: Decodable {
    let id: UUID
    let question_id: UUID
    let answer_text: String
    let is_correct_answer: Bool
    let was_selected: Bool
}

// MARK: - UI Models

struct QuizQuestion: Identifiable {
    let id = UUID()
    let questionNumber: Int
    let questionText: String
    let isCorrect: Bool
    let answers: [QuizAnswer]
}

struct QuizAnswer: Identifiable {
    let id = UUID()
    let answerText: String
    let isCorrectAnswer: Bool
    let wasSelected: Bool
}

// MARK: - Quiz Review Data

struct QuizReviewData {
    let quizTitle: String
    let completedDate: String
    let score: Int
    let correctCount: Int
    let totalQuestions: Int
    let timeSpent: String
    let questions: [QuizQuestion]
}
