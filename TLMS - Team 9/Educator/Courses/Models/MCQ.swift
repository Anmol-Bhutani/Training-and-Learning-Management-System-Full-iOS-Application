
struct MCQ: Codable {
    let question: String
    let options: [String]
    let correct: String
}

struct TrueFalse: Codable {
    let statement: String
    let is_true: Bool
}
