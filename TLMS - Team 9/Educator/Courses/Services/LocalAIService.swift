import Foundation
import FoundationModels

final class LocalAIService: AIServiceProtocol, @unchecked Sendable {
    private let session = LanguageModelSession()
    private var isReady = false
    
    static let shared = LocalAIService()
    
    private init() {
        Task {
            do {
                print("🧠 Local Model Prewarming...")
                try await session.prewarm()
                isReady = true
                print("🧠 Local Model Ready!")
            } catch {
                print("❌ Local Model Prewarm Failed: \(error.localizedDescription)")
            }
        }
    }
    
    private func waitUntilReady() async {
        while !isReady {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
    
    func generateDescription(for title: String, context: String) async throws -> String {
        if isReady {
            let promptText = "Generate a short 2-sentence description for a course titled '\(title)'. Context: \(context)"
            return try await session.respond(to: Prompt(promptText)).content.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        // Instant Fallback if model not downloaded
        return "This is a highly-rated course on '\(title)' featuring comprehensive lessons and expert instruction. Perfect for learners looking to master these skills."
    }
    
    func generateQuestions(from text: String, config: AIQuizConfig) async throws -> [QuestionModel] {
        // Wait for model to become ready (timeout after 10 seconds)
        let timeout = Date().addingTimeInterval(10)
        while !isReady && Date() < timeout {
            try? await Task.sleep(for: .milliseconds(500))
        }
        
        guard isReady else {
            throw NSError(domain: "LocalAIService", code: 503, userInfo: [NSLocalizedDescriptionKey: "Local Model failed to initialize or timed out. Check console for prewarm errors."])
        }

        let promptText = """
        Generate a quiz from the following text:
        "\(text)"
        
        Requirements:
        - \(config.mcqCount) Multiple Choice Questions (MCQ)
        - \(config.trueFalseCount) True/False Questions
        
        Output strictly valid JSON with this structure:
        {
          "questions": [
            {
              "text": "Question text",
              "type": "mcq" or "tf",
              "options": ["Option A", "Option B", "Option C", "Option D"],
              "correct_index": 0
            }
          ]
        }
        Do not include markdown formatting (like ```json), just the raw JSON string.
        """
        
        let response = try await session.respond(to: Prompt(promptText)).content
        return try parseQuestions(from: response)
    }
    
    private func parseQuestions(from text: String) throws -> [QuestionModel] {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        if cleaned.hasPrefix("```") { cleaned = String(cleaned.dropFirst(3)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
        
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "LocalAIService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to convert AI response to data"])
        }
        
        // internal struct with flexible decoding
        struct AIQuestionInternal: Codable {
            let text: String
            let type: String?
            let options: [String]?
            let correct_index: Int?
            let correctIndex: Int?
            let answer: Int? // Some AIs use 'answer'
            
            var finalType: QuestionType {
                let t = type?.lowercased() ?? "mcq"
                return (t == "tf" || t == "truefalse") ? .trueFalse : .multipleChoice
            }
            
            var finalOptions: [String] {
                options ?? ["True", "False"]
            }
            
            var finalCorrectIndex: Int {
                return correct_index ?? correctIndex ?? answer ?? 0
            }
        }
        
        struct AIResponseInternal: Codable {
            let questions: [AIQuestionInternal]
        }
        
        var questionsInternal: [AIQuestionInternal] = []
        
        // Try decoding as Object first
        if let response = try? JSONDecoder().decode(AIResponseInternal.self, from: data) {
            questionsInternal = response.questions
        }
        // Try decoding as Array
        else if let array = try? JSONDecoder().decode([AIQuestionInternal].self, from: data) {
            questionsInternal = array
        } else {
             // If both fail, try to throw the object error to get a specific message,
             // but print raw text for debugging
             print("❌ Local AI JSON Parse Error. Raw text:\n\(cleaned)")
             // Re-throw the object error
             _ = try JSONDecoder().decode(AIResponseInternal.self, from: data)
        }
        
        return questionsInternal.map { q in
            let options = q.finalOptions.enumerated().map { index, text in
                OptionModel(id: UUID(), text: text, isCorrect: index == q.finalCorrectIndex)
            }
            
            return QuestionModel(
                id: UUID(),
                type: q.finalType,
                text: q.text,
                options: options,
                points: q.finalType == .multipleChoice ? 10 : 5
            )
        }
    }
    
    func interpretIntent(query: String, role: UserRole) async throws -> AssistantIntent {
        // 1. Keyword-based matching (Instant, no assets required)
        let lowerQuery = query.lowercased()
        
        if lowerQuery.contains("dashboard") || lowerQuery.contains("home") || lowerQuery.contains("stats") {
            return .navigate(destination: role == .admin ? .adminDashboard : (role == .educator ? .educatorDashboard : .learnerDashboard))
        }
        
        if lowerQuery.contains("community") || lowerQuery.contains("chat") || lowerQuery.contains("group") {
            return .navigate(destination: .educatorCommunity)
        }
        
        if lowerQuery.contains("profile") || lowerQuery.contains("settings") || lowerQuery.contains("my account") {
            let dest: AssistantNavigationManager.Destination = role == .admin ? .adminProfile : (role == .educator ? .educatorProfile : .learnerProfile)
            return .navigate(destination: dest)
        }
        
        if lowerQuery.contains("read") || lowerQuery.contains("what does it say") || lowerQuery.contains("summarize") {
            return .readContent
        }
        
        if lowerQuery.contains("describe") || lowerQuery.contains("tell me about") || lowerQuery.contains("best") || lowerQuery.contains("top") || lowerQuery.contains("recommend") {
            // Extract potential course title (naive)
            if lowerQuery.contains("python") { return .describeCourse(courseTitle: "Python") }
            if lowerQuery.contains("swift") { return .describeCourse(courseTitle: "Swift") }
            return .describeCourse(courseTitle: nil) // Default to top courses list
        }
        
        // 2. Local Model for fuzzy matching (Requires assets)
        if isReady {
            do {
                let response = try await session.respond(to: Prompt(query)).content
                return .general(response: response)
            } catch {
                print("⚠️ Local Model Prompt failed: \(error)")
            }
        }
        
        // Final Fallback for general chat when assets are missing
        return .general(response: "I can help you navigate the app or find courses! Try asking 'show me the best courses' or 'go to my profile'.")
    }
}
