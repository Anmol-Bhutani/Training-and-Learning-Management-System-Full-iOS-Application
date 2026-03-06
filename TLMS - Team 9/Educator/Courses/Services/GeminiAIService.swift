import Foundation

final class GeminiAIService: AIServiceProtocol, @unchecked Sendable {
    private let apiKey: String = "AIzaSyCnBP4Cv0_WJXL-9sDkcmGqMOkh3x84MPA"
    private let apiURL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash-exp:generateContent"
    
    static let shared = GeminiAIService()
    private init() {}
    
    func generateDescription(for title: String, context: String) async throws -> String {
        let prompt = "Generate a professional 2-sentence description for a course titled '\(title)'. Context: \(context)"
        return try await callGemini(prompt: prompt)
    }
    
    func generateQuestions(from text: String, config: AIQuizConfig) async throws -> [QuestionModel] {
        let prompt = """
        Generate a quiz from: "\(text)"
        - \(config.mcqCount) MCQs
        - \(config.trueFalseCount) T/F
        Output JSON: {"questions": [{"text": "...", "type": "mcq/tf", "options": ["A","B","C","D"], "correct_index": 0}]}
        """
        let response = try await callGemini(prompt: prompt)
        return try parseQuestions(from: response)
    }
    
    func interpretIntent(query: String, role: UserRole) async throws -> AssistantIntent {
        let prompt = """
        Interpret intent: "\(query)" Role: \(role.rawValue)
        Possible: navigate, describeCourse, readContent, general
        Available Dests: adminDashboard, adminUsers, adminCourses, adminProfile, educatorDashboard, educatorCourses, educatorCommunity, educatorProfile, learnerDashboard, learnerNewCourses, learnerMyCourses, learnerProfile
        Output JSON: {"intent_type": "...", "destination": "...", "course_title": "...", "response": "..."}
        """
        let response = try await callGemini(prompt: prompt)
        return try parseIntent(from: response)
    }
    
    private func callGemini(prompt: String) async throws -> String {
        guard apiKey != "YOUR_GEMINI_API_KEY_HERE" else {
            throw NSError(domain: "GeminiAIService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Gemini API Key missing"])
        }
        
        var request = URLRequest(url: URL(string: "\(apiURL)?key=\(apiKey)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "contents": [[
                "parts": [["text": prompt]]
            ]]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 500
            var errorMessage = "Gemini API Error (\(statusCode))"
            
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = errorJson["error"] as? [String: Any],
               let message = error["message"] as? String {
                errorMessage = "Gemini: \(message)"
            } else {
                errorMessage = "Gemini: \(String(data: data, encoding: .utf8) ?? "Unknown Error")"
            }
            
            throw NSError(domain: "GeminiAIService", code: statusCode, userInfo: [NSLocalizedDescriptionKey: errorMessage])
        }
        
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let candidates = json?["candidates"] as? [[String: Any]]
        let content = candidates?.first?["content"] as? [String: Any]
        let parts = content?["parts"] as? [[String: Any]]
        return parts?.first?["text"] as? String ?? ""
    }
    
    private func parseIntent(from text: String) throws -> AssistantIntent {
        // Simple extraction for now
        let cleaned = cleanJSON(text)
        guard let data = cleaned.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .unknown
        }
        
        let type = json["intent_type"] as? String
        switch type {
        case "navigate":
            if let destStr = json["destination"] as? String,
               let destination = AssistantNavigationManager.Destination(rawValue: destStr) {
                return .navigate(destination: destination)
            }
        case "describeCourse":
            return .describeCourse(courseTitle: json["course_title"] as? String)
        case "readContent":
            return .readContent
        case "general":
            return .general(response: json["response"] as? String ?? "How can I help?")
        default: break
        }
        return .unknown
    }
    
    private func parseQuestions(from text: String) throws -> [QuestionModel] {
        let cleaned = cleanJSON(text)
        
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "GeminiAIService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to convert AI response to data"])
        }
        
        struct AIResponse: Codable {
            struct AIQuestion: Codable {
                let text: String
                let type: String
                let options: [String]
                let correct_index: Int
            }
            let questions: [AIQuestion]
        }
        
        do {
            let response = try JSONDecoder().decode(AIResponse.self, from: data)
            
            return response.questions.map { q in
                let type: QuestionType = q.type == "mcq" ? .multipleChoice : .trueFalse
                let options = q.options.enumerated().map { index, text in
                    OptionModel(id: UUID(), text: text, isCorrect: index == q.correct_index)
                }
                return QuestionModel(
                    id: UUID(),
                    type: type,
                    text: q.text,
                    options: options,
                    points: type == .multipleChoice ? 10 : 5
                )
            }
        } catch {
            print("Gemini JSON Parse Error: \(error)")
            print("Raw text was: \(text)")
            throw error
        }
    }
    
    private func cleanJSON(_ text: String) -> String {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        } else if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        return cleaned
    }
}
