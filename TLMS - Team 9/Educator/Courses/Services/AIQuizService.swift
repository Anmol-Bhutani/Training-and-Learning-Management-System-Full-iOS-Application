import Foundation

final class AIQuizService {
    static let shared = AIQuizService()

    private init() {}

    func generateQuiz(from text: String,
                      config: AIQuizConfig) async throws -> [QuestionModel] {
        let aiService = AIServiceFactory.shared.getService()
        return try await aiService.generateQuestions(from: text, config: config)
    }
}
