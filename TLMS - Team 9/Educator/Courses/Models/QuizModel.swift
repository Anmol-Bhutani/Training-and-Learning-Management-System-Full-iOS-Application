

import Foundation

// MARK: - Enums

enum QuestionType: String, Codable, CaseIterable {
    case multipleChoice = "multiple_choice"
    case trueFalse = "true_false"
    case shortAnswer = "short_answer"
    
    var displayName: String {
        switch self {
        case .multipleChoice: return "Multiple Choice"
        case .trueFalse: return "True/False"
        case .shortAnswer: return "Short Answer"
        }
    }
}

// MARK: - Models

struct OptionModel: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var text: String
    var isCorrect: Bool
    
    init(id: UUID = UUID(), text: String, isCorrect: Bool = false) {
        self.id = id
        self.text = text
        self.isCorrect = isCorrect
    }
}

struct QuestionModel: Identifiable, Codable, Equatable {
    let id: UUID
    var type: QuestionType
    var text: String
    var options: [OptionModel]
    var points: Int
    
    init(
        id: UUID = UUID(),
        type: QuestionType = .multipleChoice,
        text: String = "",
        options: [OptionModel] = [],
        points: Int = 1
    ) {
        self.id = id
        self.type = type
        self.text = text
        self.options = options
        self.points = points
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case type
        case text
        case options
        case points
    }
}

struct QuizModel: Identifiable, Codable {
    let id: UUID
    var title: String
    var description: String
    var questions: [QuestionModel]
    var timeLimitMinutes: Int
    var totalPoints: Int {
        questions.reduce(0) { $0 + $1.points }
    }
    let createdAt: Date?
    var courseId: UUID
    var moduleId: UUID
    var educatorId: UUID?
    
    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        questions: [QuestionModel] = [],
        timeLimitMinutes: Int = 30,
        createdAt: Date? = nil,
        courseId: UUID,
        moduleId: UUID,
        educatorId: UUID? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.questions = questions
        self.timeLimitMinutes = timeLimitMinutes
        self.createdAt = createdAt
        self.courseId = courseId
        self.moduleId = moduleId
        self.educatorId = educatorId
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case questions
        case timeLimitMinutes = "time_limit_minutes"
        case createdAt = "created_at"
        case courseId = "course_id"
        case moduleId = "module_id"
        case educatorId = "educator_id"
    }
}

// MARK: - Updated Quiz Models (QuizModel.swift)

struct QuizQuestionPoolModel: Identifiable, Codable {
    let id: UUID
    var quizId: UUID
    var text: String
    var type: String
    var options: [String]
    var correctIndex: Int
    var points: Int
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case quizId = "quiz_id"
        case text
        case type
        case options
        case correctIndex = "correct_index"
        case points
        case createdAt = "created_at"
    }
}

struct QuizAnswerModel: Identifiable, Codable {
    let id: UUID
    var quizResultId: UUID
    var questionId: UUID
    var answerText: String
    var isCorrectAnswer: Bool
    var wasSelected: Bool
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case quizResultId = "quiz_result_id"
        case questionId = "question_id"
        case answerText = "answer_text"
        case isCorrectAnswer = "is_correct_answer"
        case wasSelected = "was_selected"
        case createdAt = "created_at"
    }
}

struct QuizResultModel: Identifiable, Codable {
    let id: UUID
    var learnerId: UUID
    var quizId: UUID
    var score: Int
    var correctAnswers: Int
    var incorrectAnswers: Int
    var totalQuestions: Int
    var courseId: UUID
    var timeSpentSeconds: Int?
    var dateTaken: Date
    let createdAt: Date?
    let updatedAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case learnerId = "learner_id"
        case quizId = "quiz_id"
        case score
        case correctAnswers = "correct_answers"
        case incorrectAnswers = "incorrect_answers"
        case totalQuestions = "total_questions"
        case courseId = "course_id"
        case timeSpentSeconds = "time_spent_seconds"
        case dateTaken = "date_taken"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct EducatorQuizResultModel: Identifiable, Decodable {
    let id: UUID
    let quizId: UUID
    let courseId: UUID
    let learnerId: UUID
    let score: Int
    let correctAnswers: Int
    let incorrectAnswers: Int
    let totalQuestions: Int
    let timeSpentSeconds: Int?
    let dateTaken: Date
    let quizTitle: String
    let courseTitle: String
    let learnerName: String?
    let avatarUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case quizId = "quiz_id"
        case courseId = "course_id"
        case learnerId = "learner_id"
        case score
        case correctAnswers = "correct_answers"
        case incorrectAnswers = "incorrect_answers"
        case totalQuestions = "total_questions"
        case timeSpentSeconds = "time_spent_seconds"
        case dateTaken = "date_taken"
        case attemptedAt = "attempted_at"
        
        // Nested Join Keys
        case quizzes
        case new_courses
        case learnerprofiles
    }
    
    // Nested containers for joins
    private struct QuizInfo: Codable { let title: String }
    private struct CourseInfo: Codable { let title: String }
    private struct ProfileInfo: Codable {
        let full_name: String?
        let first_name: String?
        let last_name: String?
        let avatar_url: String?
        
        var displayName: String? {
            if let full = full_name, !full.isEmpty { return full }
            if let first = first_name, let last = last_name { return "\(first) \(last)" }
            return first_name ?? last_name
        }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(UUID.self, forKey: .id)
        quizId = try container.decode(UUID.self, forKey: .quizId)
        courseId = try container.decode(UUID.self, forKey: .courseId)
        learnerId = try container.decode(UUID.self, forKey: .learnerId)
        score = try container.decode(Int.self, forKey: .score)
        correctAnswers = try container.decode(Int.self, forKey: .correctAnswers)
        incorrectAnswers = try container.decode(Int.self, forKey: .incorrectAnswers)
        totalQuestions = try container.decode(Int.self, forKey: .totalQuestions)
        timeSpentSeconds = try container.decodeIfPresent(Int.self, forKey: .timeSpentSeconds)
        // Try both `date_taken` (legacy) and `attempted_at` (quiz_attempts table)
        if let dt = try container.decodeIfPresent(Date.self, forKey: .dateTaken) {
            dateTaken = dt
        } else if let at = try container.decodeIfPresent(Date.self, forKey: .attemptedAt) {
            dateTaken = at
        } else {
            dateTaken = Date()
        }
        
        // Decode Joins
        let quiz = try container.decodeIfPresent(QuizInfo.self, forKey: .quizzes)
        quizTitle = quiz?.title ?? "Unknown Quiz"
        
        let course = try container.decodeIfPresent(CourseInfo.self, forKey: .new_courses)
        courseTitle = course?.title ?? "Unknown Course"
        
        let profile = try container.decodeIfPresent(ProfileInfo.self, forKey: .learnerprofiles)
        learnerName = profile?.displayName
        avatarUrl = profile?.avatar_url
    }

    // Memberwise initializer to construct from separate queries when nested joins aren't available
    init(id: UUID,
         quizId: UUID,
         courseId: UUID,
         learnerId: UUID,
         score: Int,
         correctAnswers: Int,
         incorrectAnswers: Int,
         totalQuestions: Int,
         timeSpentSeconds: Int?,
         dateTaken: Date,
         quizTitle: String,
         courseTitle: String,
         learnerName: String?,
         avatarUrl: String?) {
        self.id = id
        self.quizId = quizId
        self.courseId = courseId
        self.learnerId = learnerId
        self.score = score
        self.correctAnswers = correctAnswers
        self.incorrectAnswers = incorrectAnswers
        self.totalQuestions = totalQuestions
        self.timeSpentSeconds = timeSpentSeconds
        self.dateTaken = dateTaken
        self.quizTitle = quizTitle
        self.courseTitle = courseTitle
        self.learnerName = learnerName
        self.avatarUrl = avatarUrl
    }
}
