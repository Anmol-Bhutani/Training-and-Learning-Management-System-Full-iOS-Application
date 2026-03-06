import Foundation

final class AIServiceFactory: @unchecked Sendable {
    static let shared = AIServiceFactory()
    private init() {}
    
    enum Provider {
        case openAI
        case gemini
        case local
    }
    

    func getService() -> AIServiceProtocol {
      
        return AIServiceProxy()
    }
}


private final class AIServiceProxy: AIServiceProtocol, @unchecked Sendable {
    func generateDescription(for title: String, context: String) async throws -> String {
        // Try Gemini first
        do {
            return try await GeminiAIService.shared.generateDescription(for: title, context: context)
        } catch {
            print("Gemini failed, falling back to OpenAI: \(error)")
        }
        
        // Try OpenAI
        do {
            return try await OpenAIService.shared.generateDescription(for: title, context: context)
        } catch {
            print("OpenAI failed, falling back to Local: \(error)")
        }
        
        // Final fallback to Local (Free)
        return try await LocalAIService.shared.generateDescription(for: title, context: context)
    }
    
    func generateQuestions(from text: String, config: AIQuizConfig) async throws -> [QuestionModel] {
        // Strictly use Local (Apple Foundation) AI only.
        print("🤖 Attempting Local (Apple Foundation) Quiz generation...")
        return try await LocalAIService.shared.generateQuestions(from: text, config: config)
    }
    
    func interpretIntent(query: String, role: UserRole) async throws -> AssistantIntent {
        var errors: [String] = []
        
        // 1. Try Gemini
        do {
            return try await GeminiAIService.shared.interpretIntent(query: query, role: role)
        } catch {
            errors.append("Gemini: \(error.localizedDescription)")
        }
        
        // 2. Try OpenAI
        do {
            return try await OpenAIService.shared.interpretIntent(query: query, role: role)
        } catch {
            errors.append("OpenAI: \(error.localizedDescription)")
        }
        
        // 3. Final fallback to Local
        do {
            return try await LocalAIService.shared.interpretIntent(query: query, role: role)
        } catch {
            // If all fail, provide a clean, user-friendly summary instead of a technical dump
            let hasGeminiError = errors.contains { $0.contains("Gemini") }
            let hasOpenAIError = errors.contains { $0.contains("OpenAI") }
            
            var userFriendlyMessage = "I'm having a bit of trouble connecting to my brain right now."
            if hasGeminiError && hasOpenAIError {
                userFriendlyMessage = "AI services are currently reaching their limit. Try again in a moment, or check your internet."
            }
            
            throw NSError(domain: "AIServiceProxy", code: 500, userInfo: [NSLocalizedDescriptionKey: userFriendlyMessage])
        }
    }
}
