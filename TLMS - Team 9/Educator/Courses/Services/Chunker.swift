

import Foundation


struct Chunker {
    /// Splits text into chunks of approximately `maxSize` characters.
    /// Tries to break at spaces to avoid cutting words.
    static func chunk(_ text: String, maxSize: Int = 6000) -> [String] {
        var chunks: [String] = []
        var startIndex = text.startIndex

        while startIndex < text.endIndex {
            // Determine the ideal end index based on maxSize
            let endIndex = text.index(startIndex, offsetBy: maxSize, limitedBy: text.endIndex) ?? text.endIndex
            
            var chunkEnd = endIndex
            
            // If we're not at the very end of the text, try to find a space to break at
            if chunkEnd < text.endIndex {
                // Search backwards from the hard limit for a space
                if let lastSpace = text.range(of: " ", options: .backwards, range: startIndex..<chunkEnd) {
                    chunkEnd = lastSpace.upperBound
                }
                // If no space found (very long word), we just default to the hard cut (chunkEnd)
            }
            
            let chunk = String(text[startIndex..<chunkEnd]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !chunk.isEmpty {
                chunks.append(chunk)
            }
            
            // Ensure we make progress to avoid infinite loops
            if chunkEnd == startIndex {
                // Should theoretically not happen unless maxSize is 0, but safety first:
                // Force advance by 1 char or break if stuck
                if let next = text.index(startIndex, offsetBy: 1, limitedBy: text.endIndex) {
                    startIndex = next
                } else {
                    break
                }
            } else {
                startIndex = chunkEnd
            }
        }
        
        return chunks
    }
}
