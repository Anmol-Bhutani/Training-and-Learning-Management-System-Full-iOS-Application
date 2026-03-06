

import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
final class QuizViewModel: ObservableObject {
    @Published var quiz: QuizModel?
    @Published var currentQuestionIndex: Int = 0
    @Published var selectedOptionIds: [UUID: UUID] = [:] // QuestionID: OptionID
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isFinished = false
    @Published var score: Int = 0
    @Published var totalPoints: Int = 0
    @Published var remainingTimeSeconds: Int = 0
    
    // Single attempt tracking
    @Published var hasAlreadyAttempted: Bool = false
    @Published var previousResult: PreviousQuizResult?
    
    // Submission Status Tracking
    enum SubmissionStatus {
        case idle
        case submitting
        case success
        case failure(String)
    }
    @Published var submissionStatus: SubmissionStatus = .idle
    
    struct PreviousQuizResult {
        let score: Int
        let totalQuestions: Int
        let correctAnswers: Int
        let dateTaken: String
    }
    
    private var timer: Timer?
    
    var remainingTimeFormatted: String {
        let minutes = remainingTimeSeconds / 60
        let seconds = remainingTimeSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private let client = SupabaseService.shared.client
    private let quizService = QuizService.shared
    
    var currentQuestion: QuestionModel? {
        guard let quiz = quiz, currentQuestionIndex < quiz.questions.count else { return nil }
        return quiz.questions[currentQuestionIndex]
    }
    
    var progress: Double {
        guard let quiz = quiz, !quiz.questions.isEmpty else { return 0 }
        return Double(currentQuestionIndex + 1) / Double(quiz.questions.count)
    }
    
    var isLastQuestion: Bool {
        guard let quiz = quiz else { return true }
        return currentQuestionIndex == quiz.questions.count - 1
    }
    
    func fetchQuiz(id: UUID) async {
        isLoading = true
        errorMessage = nil
        hasAlreadyAttempted = false
        previousResult = nil
        
        do {
            // First, check if the user has already attempted this quiz
            let session = try await client.auth.session
            let userID = session.user.id
            
            print("🔍 QuizViewModel: Checking for previous attempts for quiz ID: \(id)")
            
            struct QuizResultCheck: Decodable {
                let quiz_id: UUID
                let learner_id: UUID
                let score: Int
                let total_questions: Int
                let correct_answers: Int
                let date_taken: String
            }
            
            let existingResults: [QuizResultCheck] = try await client
                .from("quiz_results")
                .select("quiz_id, learner_id, score, total_questions, correct_answers, date_taken")
                .eq("quiz_id", value: id)
                .eq("learner_id", value: userID)
                .limit(1)
                .execute()
                .value
            
            if let existingResult = existingResults.first {
                print("⚠️ QuizViewModel: User has already attempted this quiz")
                hasAlreadyAttempted = true
                previousResult = PreviousQuizResult(
                    score: existingResult.score,
                    totalQuestions: existingResult.total_questions,
                    correctAnswers: existingResult.correct_answers,
                    dateTaken: existingResult.date_taken
                )
                
                // Still load quiz metadata for display purposes
                let fetchedQuiz = try await quizService.fetchQuiz(id: id)
                self.quiz = fetchedQuiz
                self.totalPoints = fetchedQuiz.totalPoints
                self.score = existingResult.score * fetchedQuiz.totalPoints / 100
                
                isLoading = false
                return
            }
            
            // No previous attempt - load quiz for new attempt
            print("🔍 QuizViewModel: Fetching quiz with ID: \(id)")
            let fetchedQuiz = try await quizService.fetchQuiz(id: id)
            print("✅ QuizViewModel: Quiz loaded - \(fetchedQuiz.title) with \(fetchedQuiz.questions.count) questions")
            self.quiz = fetchedQuiz
            self.totalPoints = fetchedQuiz.totalPoints
            self.remainingTimeSeconds = fetchedQuiz.timeLimitMinutes * 60
            startTimer()
        } catch {
            print("❌ QuizViewModel Error: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            errorMessage = "Failed to load quiz. Quiz ID: \(id.uuidString.prefix(8))..."
        }
        
        isLoading = false
    }
    
    private func startTimer() {
        stopTimer() // Clear any existing
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                if self.remainingTimeSeconds > 0 {
                    self.remainingTimeSeconds -= 1
                } else {
                    self.finishQuiz()
                }
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func selectOption(questionId: UUID, optionId: UUID) {
        selectedOptionIds[questionId] = optionId
    }
    
    func nextQuestion() {
        guard let quiz = quiz else { return }
        if currentQuestionIndex < quiz.questions.count - 1 {
            currentQuestionIndex += 1
        } else {
            finishQuiz()
        }
    }
    
    func previousQuestion() {
        if currentQuestionIndex > 0 {
            currentQuestionIndex -= 1
        }
    }
    
    private func finishQuiz() {
        stopTimer()
        calculateScore()
        isFinished = true
        
        Task {
            await submitResults()
        }
    }
    
    private func calculateScore() {
        guard let quiz = quiz else { return }
        var totalScore = 0
        
        for question in quiz.questions {
            if let selectedId = selectedOptionIds[question.id],
               let selectedOption = question.options.first(where: { $0.id == selectedId }),
               selectedOption.isCorrect {
                totalScore += question.points
            }
        }
        
        self.score = totalScore
    }
    
    private func submitResults() async {
        guard let quiz = quiz else { return }
        
        await MainActor.run {
            self.submissionStatus = .submitting
        }
        
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            let correctCount = quiz.questions.filter { q in
                if let selectedId = selectedOptionIds[q.id],
                   let selectedOption = q.options.first(where: { $0.id == selectedId }) {
                    return selectedOption.isCorrect
                }
                return false
            }.count
            
            struct QuizResultInsert: Encodable {
                let quiz_id: UUID
                let learner_id: UUID
                // quiz_title removed as it's not in the table
                let score: Int
                let total_questions: Int
                let correct_answers: Int
                let incorrect_answers: Int
                let date_taken: Date
                let course_id: UUID
                let time_spent_seconds: Int
            }
            
            let timeSpent = (quiz.timeLimitMinutes * 60) - remainingTimeSeconds
            
            // Safely compute percentage score (avoid division by zero)
            let percentScore: Int
            if totalPoints > 0 {
                percentScore = Int((Double(score) / Double(totalPoints)) * 100)
            } else {
                percentScore = score
            }

            let payload = QuizResultInsert(
                quiz_id: quiz.id,
                learner_id: userID,
                score: percentScore,
                total_questions: quiz.questions.count,
                correct_answers: correctCount,
                incorrect_answers: quiz.questions.count - correctCount,
                date_taken: Date(),
                course_id: quiz.courseId,
                time_spent_seconds: timeSpent
            )
            
            print("🚀 submitting payload for user \(userID)")
            
            // Insert result into `quiz_results` and read back the inserted row
            let resultResponse: QuizResultResponse = try await client
                .from("quiz_results")
                .insert(payload)
                .select()
                .single()
                .execute()
                .value

            print("✅ Quiz results submitted successfully: \(resultResponse.id)")
            
            // Insert Answers
            struct AnswerInsert: Encodable {
                let quiz_result_id: UUID
                let quiz_id: UUID
                let question_id: UUID
                let answer_text: String
                let is_correct_answer: Bool
                let was_selected: Bool
            }
            
            var answerPayloads: [AnswerInsert] = []
            
            for question in quiz.questions {
                if let selectedId = selectedOptionIds[question.id],
                   let selectedOption = question.options.first(where: { $0.id == selectedId }) {
                    
                    answerPayloads.append(AnswerInsert(
                        quiz_result_id: resultResponse.id,
                        quiz_id: quiz.id,
                        question_id: question.id,
                        answer_text: selectedOption.text,
                        is_correct_answer: selectedOption.isCorrect,
                        was_selected: true
                    ))
                }
            }
            
            if !answerPayloads.isEmpty {
                try await client
                    .from("quiz_answers")
                    .insert(answerPayloads)
                    .execute()
                print("✅ Detailed answers submitted")
            }
            
            await MainActor.run {
                self.submissionStatus = .success
            }
            
        } catch {
            print("❌ Failed to submit quiz results: \(error)")
            await MainActor.run {
                self.submissionStatus = .failure(error.localizedDescription)
                self.errorMessage = "Failed to submit results: \(error.localizedDescription)"
            }
        }
    }
}
