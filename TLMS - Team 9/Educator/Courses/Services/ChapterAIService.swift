//
//  ChapterAIService.swift
//

import Foundation
import FoundationModels

final class ChapterAIService {

    private let session = LanguageModelSession()
    private var isReady = false

    init() {
        Task { [weak self] in
            guard let self = self else { return }
            try? await self.session.prewarm()
            self.isReady = true
            print("AI session ready ✔️")
        }
    }

    // Wait for model to be warm
    private func waitUntilReady() async {
        while !isReady {
            try? await Task.sleep(for: .milliseconds(200))
        }
    }

    func generateMCQs(from text: String,
                      topicID: UUID,
                      chapterID: UUID) async throws -> [MCQ] {

        await waitUntilReady()

        var results: [MCQ] = []
        let chunks = Chunker.chunk(text, maxSize: 6000)

        for chunk in chunks {
            let prompt = Prompt(PromptFactory.mcqPrompt(text: chunk))

            let raw = try await AIErrorHandler.retry {
                try await self.session.respond(to: prompt).content
            }

            let cleaned = JSONCleaner.clean(raw)

            guard let data = cleaned.data(using: .utf8),
                  let dict = try? JSONDecoder().decode([String: [MCQ]].self, from: data),
                  let pool = dict["mcq_pool"] else {
                continue
            }

            results.append(contentsOf: pool)
        }

        return results
    }

    func generateTrueFalse(from text: String,
                           topicID: UUID,
                           chapterID: UUID) async throws -> [TrueFalse] {

        await waitUntilReady()

        var results: [TrueFalse] = []
        let chunks = Chunker.chunk(text, maxSize: 6000)

        for chunk in chunks {
            let prompt = Prompt(PromptFactory.trueFalsePrompt(text: chunk))

            let raw = try await AIErrorHandler.retry {
                try await self.session.respond(to: prompt).content
            }

            let cleaned = JSONCleaner.clean(raw)

            guard let data = cleaned.data(using: .utf8),
                  let dict = try? JSONDecoder().decode([String: [TrueFalse]].self, from: data),
                  let pool = dict["true_false_pool"] else {
                continue
            }

            results.append(contentsOf: pool)
        }

        return results
    }
}

extension ChapterAIService {

    func generateQuiz(from text: String,
                      config: AIQuizConfig) async throws -> [QuestionModel] {

        await waitUntilReady()

        var result: [QuestionModel] = []

        // MCQ
        if config.mcqCount > 0 {
            let mcqs = try await generateMCQs(from: text,
                                              topicID: UUID(),
                                              chapterID: UUID())

            for mcq in mcqs.prefix(config.mcqCount) {
                let opts = mcq.options.map {
                    OptionModel(id: UUID(), text: $0, isCorrect: $0 == mcq.correct)
                }

                result.append(
                    QuestionModel(
                        id: UUID(),
                        type: .multipleChoice,
                        text: mcq.question,
                        options: opts,
                        points: 10
                    )
                )
            }
        }

        // TRUE/FALSE
        if config.trueFalseCount > 0 {
            let tfs = try await generateTrueFalse(from: text,
                                                  topicID: UUID(),
                                                  chapterID: UUID())

            for tf in tfs.prefix(config.trueFalseCount) {
                let opts = [
                    OptionModel(id: UUID(), text: "True", isCorrect: tf.is_true),
                    OptionModel(id: UUID(), text: "False", isCorrect: !tf.is_true)
                ]

                result.append(
                    QuestionModel(
                        id: UUID(),
                        type: .trueFalse,
                        text: tf.statement,
                        options: opts,
                        points: 5
                    )
                )
            }
        }

        return result
    }
}
