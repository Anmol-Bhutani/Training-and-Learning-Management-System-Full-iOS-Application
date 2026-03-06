
import Foundation

struct AIQuizConfig {
    let mcqCount: Int
    let trueFalseCount: Int
    var totalQuestions: Int { mcqCount + trueFalseCount }
}
