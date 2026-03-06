

import Foundation
import SwiftUI
import Combine

@MainActor
class CreateQuizViewModel: ObservableObject {
    @Published var quizTitle: String = ""
    @Published var quizDescription: String = ""
    @Published var questions: [QuestionModel] = []
    @Published var timeLimitMinutes: Int = 30
    
    // IDs needed for saving
    var courseId: UUID?
    var moduleId: UUID?
    var educatorId: UUID?
    
    var totalQuestions: Int {
        questions.count
    }
    
    var totalPoints: Int {
        questions.reduce(0) { $0 + $1.points }
    }
    
    init() {
        // Start with one default question
        addQuestion()
    }
    
    func addQuestion() {
        let newQuestion = QuestionModel(
            type: .multipleChoice,
            text: "",
            points: 1
        )
        questions.append(newQuestion)
    }
    
    func deleteQuestion(at index: Int) {
        guard index < questions.count else { return }
        questions.remove(at: index)
    }
    
    func duplicateQuestion(at index: Int) {
        guard index < questions.count else { return }
        let original = questions[index]
        let duplicate = QuestionModel(
            type: original.type,
            text: original.text,
            options: original.options.map { OptionModel(text: $0.text, isCorrect: $0.isCorrect) },
            points: original.points
        )
        
        if index >= questions.count - 1 {
            questions.append(duplicate)
        } else {
            questions.insert(duplicate, at: index + 1)
        }
    }
    
    func updateQuestionType(at index: Int, to newType: QuestionType) {
        guard index < questions.count else { return }
        
        let currentQuestion = questions[index]
        let newQuestion = QuestionModel(
            id: currentQuestion.id,
            type: newType,
            text: currentQuestion.text,
            points: currentQuestion.points
        )
        questions[index] = newQuestion
    }
    
    func addOption(to questionIndex: Int) {
        guard questionIndex < questions.count,
              questions[questionIndex].type == .multipleChoice else { return }
        
        let newOption = OptionModel(text: "", isCorrect: false)
        questions[questionIndex].options.append(newOption)
    }
    
    func removeOption(at optionIndex: Int, from questionIndex: Int) {
        guard questionIndex < questions.count,
              optionIndex < questions[questionIndex].options.count,
              questions[questionIndex].options.count > 2 else { return }
        
        questions[questionIndex].options.remove(at: optionIndex)
    }
    
    func toggleCorrectOption(at optionIndex: Int, in questionIndex: Int) {
        guard questionIndex < questions.count,
              optionIndex < questions[questionIndex].options.count else { return }
        
        let currentValue = questions[questionIndex].options[optionIndex].isCorrect
        
        // For multiple choice, only one option can be correct
        if questions[questionIndex].type == .multipleChoice {
            for i in questions[questionIndex].options.indices {
                questions[questionIndex].options[i].isCorrect = false
            }
        }
        
        questions[questionIndex].options[optionIndex].isCorrect = !currentValue
    }
    
    // MARK: - Save to Database
    
    func saveQuizToDB() async throws {
        guard let courseId = courseId,
              let moduleId = moduleId,
              let educatorId = educatorId else {
            throw NSError(domain: "CreateQuizViewModel", code: -1, 
                          userInfo: [NSLocalizedDescriptionKey: "Missing required IDs for saving quiz"])
        }
        
        let quiz = QuizModel(
            title: quizTitle,
            description: quizDescription,
            questions: questions,
            timeLimitMinutes: timeLimitMinutes,
            courseId: courseId,
            moduleId: moduleId,
            educatorId: educatorId
        )
        
        // Use QuizService to save
        _ = try await QuizService.shared.createQuiz(
            quiz,
            educatorId: educatorId,
            courseId: courseId,
            moduleId: moduleId,
            orderIndex: 0 // Will be set correctly by caller
        )
    }
}


