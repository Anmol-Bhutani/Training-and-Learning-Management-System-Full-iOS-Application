import Foundation

final class OpenAIService: AIServiceProtocol, @unchecked Sendable {
    private let apiKey: String = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    private let apiURL = URL(string: "https://api.openai.com/v1/chat/completions")!
    
    static let shared = OpenAIService()
    private init() {}
    
    func generateDescription(for title: String, context: String) async throws -> String {
        let prompt = """
        Generate a professional and engaging description for a course or module titled "\(title)".
        Context: \(context)
        
        Requirements:
        1. Keep it concise (2-3 sentences).
        2. Highlight key learning objectives.
        3. Use a friendly but professional tone.
        """
        
        return try await callOpenAI(prompt: prompt)
    }
    
    func generateQuestions(from text: String, config: AIQuizConfig) async throws -> [QuestionModel] {
        let prompt = """
        Generate a quiz based on the following text:
        "\(text)"
        
        Configuration:
        - \(config.mcqCount) Multiple Choice Questions
        - \(config.trueFalseCount) True/False Questions
        
        Format the output as a valid JSON with the following structure:
        {
          "questions": [
            {
              "text": "Question text?",
              "type": "mcq" or "tf",
              "options": ["Opt 1", "Opt 2", "Opt 3", "Opt 4"],
              "correct_index": 0
            }
          ]
        }
        """
        
        let response = try await callOpenAI(prompt: prompt)
        return try parseQuestions(from: response)
    }

    func interpretIntent(query: String, role: UserRole) async throws -> AssistantIntent {
        let prompt = """
        Interpret the user's intent from this query: "\(query)"
        Current User Role: \(role.rawValue)

        Possible Intents:
        1. Navigate: Use for general tab switching (e.g., "go to dashboard", "open community", "my profile").
        2. Describe Course: Use when the user asks about a specific course or "top courses" (e.g., "tell me about Python", "what are the best courses").
        3. Read Content: Use when the user specifically asks to read the current page (e.g., "read this page", "what does it say here").
        4. General: Use for anything else, conversational questions, or information requests.

        Available Destinations for Navigation:
        - Admin: adminDashboard, adminUsers, adminCourses, adminProfile
        - Educator: educatorDashboard, educatorCourses, educatorCommunity, educatorProfile
        - Learner: learnerDashboard, learnerNewCourses, learnerMyCourses, learnerProfile

        Output JSON format:
        {
          "intent_type": "navigate" | "describeCourse" | "readContent" | "general",
          "destination": "enum_value_string" | null,
          "course_title": "string" | null,
          "response": "friendly_fallback_response_if_general" | null
        }
        """

        let response = try await callOpenAI(prompt: prompt)
        return try parseIntent(from: response)
    }
    
    private func parseIntent(from jsonString: String) throws -> AssistantIntent {
        var cleaned = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") { cleaned = String(cleaned.dropFirst(7)) }
        if cleaned.hasSuffix("```") { cleaned = String(cleaned.dropLast(3)) }
        
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "OpenAIService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse intent"])
        }
        
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let type = json?["intent_type"] as? String
        
        switch type {
        case "navigate":
            if let destStr = json?["destination"] as? String,
               let destination = AssistantNavigationManager.Destination(rawValue: destStr) {
                return .navigate(destination: destination)
            }
        case "describeCourse":
            return .describeCourse(courseTitle: json?["course_title"] as? String)
        case "readContent":
            return .readContent
        case "general":
            return .general(response: json?["response"] as? String ?? "How can I help you?")
        default:
            break
        }
        
        return .unknown
    }

    private func callOpenAI(prompt: String) async throws -> String {
        guard !apiKey.isEmpty else {
            throw NSError(domain: "OpenAIService", code: 401, userInfo: [NSLocalizedDescriptionKey: "OpenAI API Key is missing. Please provide it in OpenAIService.swift."])
        }
        
        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("Application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "model": "gpt-3.5-turbo",
            "messages": [
                ["role": "system", "content": "You are a helpful educational assistant."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 500
            var finalError = "Unknown OpenAI Error (\(statusCode))"
            
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorDetail = errorJson["error"] as? [String: Any],
               let message = errorDetail["message"] as? String {
                finalError = message
            } else {
                finalError = String(data: data, encoding: .utf8) ?? finalError
            }
            
            throw NSError(domain: "OpenAIService", code: statusCode, userInfo: [NSLocalizedDescriptionKey: finalError])
        }
        
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = json?["choices"] as? [[String: Any]]
        let message = choices?.first?["message"] as? [String: Any]
        return message?["content"] as? String ?? ""
    }
    
    private func parseQuestions(from jsonString: String) throws -> [QuestionModel] {
        // Clean the string in case AI added markdown code blocks
        var cleaned = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "OpenAIService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to convert AI response to data"])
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
    }
}
