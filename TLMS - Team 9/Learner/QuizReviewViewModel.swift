
import Foundation
import Supabase
import SwiftUI
import Combine

@MainActor
final class QuizReviewViewModel: ObservableObject {
    
    @Published var reviewData: QuizReviewData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    
    func fetchReviewData(for quiz: LearnerQuizResult) {
        Task {
            await loadReview(for: quiz)
        }
    }
    
    private func loadReview(for quiz: LearnerQuizResult) async {
        isLoading = true
        errorMessage = nil
        
        do {
            print("🟡 Loading quiz review from database: \(quiz.title)")
            
            // 1. Fetch Questions for the Quiz
            struct QuestionDB: Decodable {
                let id: UUID
                let text: String
                let type: String
                let options: [String]
                let correct_index: Int
                let points: Int
            }
            
            let questionsDB: [QuestionDB] = try await client
                .from("quiz_question_pool")
                .select()
                .eq("quiz_id", value: quiz.quizId)
                .execute()
                .value
                
            // 2. Fetch User Answers for this Result
            struct AnswerDB: Decodable {
                let question_id: UUID
                let answer_text: String
                let is_correct_answer: Bool
                let was_selected: Bool
            }
            
            let answersDB: [AnswerDB] = try await client
                .from("quiz_answers")
                .select()
                .eq("quiz_result_id", value: quiz.id)
                .execute()
                .value
            
            // 3. Map to UI models
            let questions = questionsDB.enumerated().map { index, q -> QuizQuestion in
                // Find user's answer(s) for this question
                let userAnswers = answersDB.filter { $0.question_id == q.id }
                
                // Map options to UI answers
                let uiAnswers = q.options.enumerated().map { optIndex, optText in
                    // Determine if this option is the correct one defined by the question
                    let isCorrectDefinition = (optIndex == q.correct_index)
                    
                    // Determine if the user selected this option
                    // We assume quiz_answers stores the selected option text
                    let isSelected = userAnswers.contains { $0.answer_text == optText && $0.was_selected }
                    
                    return QuizAnswer(
                        answerText: optText,
                        isCorrectAnswer: isCorrectDefinition,
                        wasSelected: isSelected
                    )
                }
                
                // Determine if the question was answered correctly overall
                // (User selected the correct option AND didn't select wrong ones)
                // For single choice, simple check.
                let selectedCorrectly = uiAnswers.contains { $0.isCorrectAnswer && $0.wasSelected }
                let selectedWrongly = uiAnswers.contains { !$0.isCorrectAnswer && $0.wasSelected }
                let isQuestionCorrect = selectedCorrectly && !selectedWrongly

                return QuizQuestion(
                    questionNumber: index + 1,
                    questionText: q.text,
                    isCorrect: isQuestionCorrect,
                    answers: uiAnswers
                )
            }
            
            // Calculate time spent using data if available or estimate
            let timeSpent = "Completed" // Simplified as we don't have exact time in LearnerQuizResult easily passed here without fetch
            
            reviewData = QuizReviewData(
                quizTitle: quiz.title,
                completedDate: quiz.date,
                score: quiz.score,
                correctCount: quiz.correct,
                totalQuestions: quiz.totalQuestions,
                timeSpent: timeSpent,
                questions: questions
            )
            
            print("✅ Quiz review loaded: \(questions.count) questions from database")
            
        } catch {
            print("❌ Failed to load quiz review: \(error)")
            errorMessage = "Failed to load quiz details. Please try again."
            
            // Empty state
            reviewData = QuizReviewData(
                quizTitle: quiz.title,
                completedDate: quiz.date,
                score: quiz.score,
                correctCount: quiz.correct,
                totalQuestions: quiz.totalQuestions,
                timeSpent: "0m",
                questions: []
            )
        }
        
        isLoading = false
    }
}
