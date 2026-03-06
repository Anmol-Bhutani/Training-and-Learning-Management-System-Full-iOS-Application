import Foundation
import Supabase

final class QuizService {
    static let shared = QuizService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Create Quiz
    
    /// Creates a quiz and its questions in a transaction-like manner
    func createQuiz(_ quiz: QuizModel, educatorId: UUID, courseId: UUID, moduleId: UUID, orderIndex: Int) async throws -> UUID {
        print("Creating quiz with title: \(quiz.title) and total points: \(quiz.totalPoints)")
        // 1. Insert Quiz Metadata
        struct QuizInsertPayload: Encodable {
            let id: UUID
            let title: String
            let description: String
            let educator_id: UUID
            let total_points: Int
            let course_id: UUID
            let module_id: UUID
        }
        
        let quizPayload = QuizInsertPayload(
            id: quiz.id,
            title: quiz.title,
            description: quiz.description,
            educator_id: educatorId,
            total_points: quiz.totalPoints,
            course_id: courseId,
            module_id: moduleId
        )
        
        try await client
            .from("quizzes")
            .insert(quizPayload)
            .execute()
        print("Quiz metadata inserted successfully for quiz ID: \(quiz.id.uuidString)")
        
        // 2. Insert Questions
        struct QuestionInsertPayload: Encodable {
            let quiz_id: UUID
            let text: String
            let type: String
            let options: [String]
            let correct_index: Int
            let points: Int
        }
        
        // Updated to use QuizQuestionPoolModel directly
        let questionPayloads = quiz.questions.map { q -> QuestionInsertPayload in
            let optionStrings = q.options.map { $0.text }
            let correctIndex = q.options.firstIndex(where: { $0.isCorrect }) ?? 0
            
            return QuestionInsertPayload(
                quiz_id: quiz.id,
                text: q.text,
                type: q.type.rawValue,
                options: optionStrings,
                correct_index: correctIndex,
                points: q.points
            )
        }

        if !questionPayloads.isEmpty {
            try await client
                .from("quiz_question_pool") // Updated table name
                .insert(questionPayloads)
                .execute()
            print("Questions inserted successfully for quiz ID: \(quiz.id.uuidString)")
        }

        // Add a lesson entry for the quiz
        let lesson = LessonModel(
            id: UUID(),
            courseId: courseId,
            moduleId: moduleId,
            title: quiz.title,
            type: .quiz,
            info: "\(quiz.questions.count) Qs",
            subInfo: "Just Now",
            status: "Published",
            contentURL: nil,
            fileURL: nil,
            duration: "\(quiz.timeLimitMinutes) min",
            orderIndex: orderIndex,
            isWeighted: true,
            quizId: quiz.id,
            createdAt: Date()
        )

        print("Attempting to add lesson for quiz ID: \(quiz.id.uuidString)")
        do {
            try await LessonService.shared.createLesson(lesson)
            print("Lesson added successfully for quiz ID: \(quiz.id.uuidString)")
        } catch {
            print("Failed to add lesson for quiz ID: \(quiz.id.uuidString). Error: \(error.localizedDescription)")
            throw error
        }

        print("Quiz creation completed successfully for quiz ID: \(quiz.id.uuidString)")
        return quiz.id
    }
    
    // MARK: - Fetch Quiz
    
    func fetchQuiz(id: UUID) async throws -> QuizModel {
        // Fetch quiz metadata
        let quizData: QuizModelResponse = try await client
            .from("quizzes")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value
            
        // Fetch questions from pool
        let questionsData: [QuestionResponse] = try await client
            .from("quiz_question_pool")
            .select()
            .eq("quiz_id", value: id)
            .execute()
            .value
            
        let questions = questionsData.map { qr -> QuestionModel in
            let type = QuestionType(rawValue: qr.type) ?? .multipleChoice
            let options = qr.options.enumerated().map { (index, text) in
                OptionModel(text: text, isCorrect: index == qr.correct_index)
            }
            return QuestionModel(
                id: qr.id,
                type: type,
                text: qr.text,
                options: options,
                points: qr.points
            )
        }
        
        return QuizModel(
            id: quizData.id,
            title: quizData.title,
            description: quizData.description,
            questions: questions,
            courseId: quizData.course_id,
            moduleId: quizData.module_id
        )
    }
    // MARK: - Fetch Results
    
    func fetchQuizResults(quizId: UUID) async throws -> [EducatorQuizResultModel] {
        // Prefer canonical `quiz_attempts` table, but fall back to legacy `quiz_results` if relationships aren't available
        do {
            let results: [EducatorQuizResultModel] = try await client
                .from("quiz_attempts")
                .select("""
                    *,
                    quizzes:quiz_id(title),
                    new_courses:course_id(title),
                    learnerprofiles:learner_id(full_name, first_name, last_name, avatar_url)
                """)
                .eq("quiz_id", value: quizId)
                .order("attempted_at", ascending: false)
                .execute()
                .value

            return results
        } catch {
            // Some Supabase/PostgREST setups don't expose FK relationships for `quiz_attempts` in the schema cache.
            // Fall back to the older `quiz_results` view/table which already has joins configured.
            print("QuizService: quiz_attempts query failed, falling back to quiz_results: \(error)")
            // Try a safe, joinless fetch and then assemble joined data client-side.
            struct RawQuizRow: Decodable {
                let id: UUID
                let learner_id: UUID?
                let quiz_id: UUID?
                let course_id: UUID?
                let score: Int?
                let correct_answers: Int?
                let incorrect_answers: Int?
                let total_questions: Int?
                let time_spent_seconds: Int?
                let date_taken: Date?
            }

            let rows: [RawQuizRow] = try await client
                .from("quiz_results")
                .select()
                .eq("quiz_id", value: quizId)
                .order("date_taken", ascending: false)
                .execute()
                .value

            // Collect ids to batch fetch related metadata
            let learnerIds = Array(Set(rows.compactMap { $0.learner_id }))
            let quizIds = Array(Set(rows.compactMap { $0.quiz_id }))
            let courseIds = Array(Set(rows.compactMap { $0.course_id }))

            // Fetch learners
            var learnersById: [UUID: (displayName: String?, avatarUrl: String?)] = [:]
            if !learnerIds.isEmpty {
                struct LP: Decodable { let id: UUID; let full_name: String?; let first_name: String?; let last_name: String?; let avatar_url: String? }
                let learnerRows: [LP] = try await client
                    .from("learnerprofiles")
                    .select("id, full_name, first_name, last_name, avatar_url")
                    .in("id", values: learnerIds)
                    .execute()
                    .value

                for l in learnerRows {
                    let name = l.full_name ?? {
                        if let f = l.first_name, let s = l.last_name { return "\(f) \(s)" }
                        return l.first_name ?? l.last_name
                    }()
                    learnersById[l.id] = (displayName: name, avatarUrl: l.avatar_url)
                }
            }

            // Fetch quiz titles
            var quizzesById: [UUID: String] = [:]
            if !quizIds.isEmpty {
                struct QInfo: Decodable { let id: UUID; let title: String? }
                let qrows: [QInfo] = try await client
                    .from("quizzes")
                    .select("id, title")
                    .in("id", values: quizIds)
                    .execute()
                    .value
                for q in qrows { quizzesById[q.id] = q.title ?? "" }
            }

            // Fetch course titles
            var coursesById: [UUID: String] = [:]
            if !courseIds.isEmpty {
                struct CInfo: Decodable { let id: UUID; let title: String? }
                let crows: [CInfo] = try await client
                    .from("new_courses")
                    .select("id, title")
                    .in("id", values: courseIds)
                    .execute()
                    .value
                for c in crows { coursesById[c.id] = c.title ?? "" }
            }

            // Assemble EducatorQuizResultModel
            var assembled: [EducatorQuizResultModel] = []
            for r in rows {
                guard let lid = r.learner_id, let qid = r.quiz_id, let cid = r.course_id else { continue }
                let quizTitle = quizzesById[qid] ?? "Unknown Quiz"
                let courseTitle = coursesById[cid] ?? "Unknown Course"
                let learnerInfo = learnersById[lid]
                let learnerName = learnerInfo?.displayName
                let avatar = learnerInfo?.avatarUrl
                let dateTaken = r.date_taken ?? Date()

                let model = EducatorQuizResultModel(
                    id: r.id,
                    quizId: qid,
                    courseId: cid,
                    learnerId: lid,
                    score: r.score ?? 0,
                    correctAnswers: r.correct_answers ?? 0,
                    incorrectAnswers: r.incorrect_answers ?? 0,
                    totalQuestions: r.total_questions ?? 0,
                    timeSpentSeconds: r.time_spent_seconds,
                    dateTaken: dateTaken,
                    quizTitle: quizTitle,
                    courseTitle: courseTitle,
                    learnerName: learnerName,
                    avatarUrl: avatar
                )

                assembled.append(model)
            }

            return assembled
        }
    }
}

// MARK: - Response Models

struct QuizModelResponse: Decodable {
    let id: UUID
    let title: String
    let description: String
    let course_id: UUID
    let module_id: UUID
}

struct QuestionResponse: Decodable {
    let id: UUID
    let text: String
    let type: String
    let options: [String]
    let correct_index: Int
    let points: Int
}
