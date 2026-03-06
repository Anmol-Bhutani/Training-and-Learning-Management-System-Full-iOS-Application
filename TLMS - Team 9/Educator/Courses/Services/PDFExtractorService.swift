
import Foundation
import PDFKit

final class PDFExtractorService {
    static let shared = PDFExtractorService()

    private init() {}

    func extractText(from urls: [URL]) async throws -> String {
        var combined = ""
        print("🔍 PDFExtractorService: Starting extraction from \(urls.count) URLs")

        for url in urls {
            do {
                print("🔍 PDFExtractorService: Extracting from \(url.lastPathComponent)")
                let text = try await extractSingle(url: url)
                let cleaned = cleanText(text)
                print("🔍 PDFExtractorService: Extracted \(text.count) chars, Cleaned \(cleaned.count) chars from \(url.lastPathComponent)")
                
                if cleaned.count >= 1 { // Relaxed from 30
                    combined += "\n--- PDF: \(url.lastPathComponent) ---\n"
                    combined += cleaned + "\n"
                } else {
                    print("⚠️ PDFExtractorService: No readable text found in \(url.lastPathComponent)")
                }
            } catch {
                // Log error but continue with other PDFs
                print("❌ PDFExtractorService: Failed to extract text from \(url.lastPathComponent): \(error.localizedDescription)")
            }
        }

        let result = combined.trimmingCharacters(in: .whitespacesAndNewlines)
        print("🔍 PDFExtractorService: Total combined text length: \(result.count)")
        return result
    }

    private func extractSingle(url: URL) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            guard let doc = PDFDocument(url: url) else { 
                print("❌ PDFExtractorService: Could not initialize PDFDocument from \(url.path)")
                return "" 
            }
            print("🔍 PDFExtractorService: PDFDocument initialized, page count: \(doc.pageCount) for \(url.lastPathComponent)")
            
            let text = (0..<doc.pageCount)
                .compactMap { index -> String? in
                    let pageText = doc.page(at: index)?.string
                    if pageText == nil || pageText?.isEmpty == true {
                        print("⚠️ PDFExtractorService: Page \(index) has no selectable text")
                    }
                    return pageText
                }
                .joined(separator: "\n")
            
            return text
        }.value
    }

    private func cleanText(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\t", with: " ")
            .replacingOccurrences(of: "\n\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
