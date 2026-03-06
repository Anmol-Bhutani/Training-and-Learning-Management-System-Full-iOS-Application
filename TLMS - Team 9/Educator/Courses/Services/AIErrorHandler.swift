

import Foundation
import FoundationModels

struct AIErrorHandler {
    static func retry<T>(attempts: Int = 3, task: @escaping () async throws -> T) async throws -> T {
        var lastError: Error?
        for _ in 0..<attempts {
            do { return try await task() }
            catch { lastError = error; try? await Task.sleep(nanoseconds: 800_000_000) }
        }
        throw lastError ?? NSError(domain: "AIError", code: -1)
    }
}
