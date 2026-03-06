import Foundation
import Supabase

protocol AIServiceProtocol: Sendable {
    /// Generates a course or module description based on a title and optional context.
    func generateDescription(for title: String, context: String) async throws -> String
    
    /// Generates quiz questions from a given text and configuration.
    func generateQuestions(from text: String, config: AIQuizConfig) async throws -> [QuestionModel]
    
    /// Interprets the user's natural language query into a structured intent.
    func interpretIntent(query: String, role: UserRole) async throws -> AssistantIntent
}

enum AssistantIntent: Codable {
    case navigate(destination: AssistantNavigationManager.Destination)
    case describeCourse(courseTitle: String?)
    case readContent
    case general(response: String)
    case unknown
}
