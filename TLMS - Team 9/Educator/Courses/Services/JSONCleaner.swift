import Foundation

struct JSONCleaner {
    static func clean(_ output: String) -> String {

        var out = output

        // Remove markdown fences if model sends them
        out = out.replacingOccurrences(of: "```json", with: "")
        out = out.replacingOccurrences(of: "```", with: "")

        guard let start = out.firstIndex(of: "{"),
              let end = out.lastIndex(of: "}") else {
            return out
        }

        var json = String(out[start...end])

        json = json.replacingOccurrences(of: ",]", with: "]")
        json = json.replacingOccurrences(of: ",}", with: "}")

        json = json.components(separatedBy: .controlCharacters).joined()

        return json
    }
}
