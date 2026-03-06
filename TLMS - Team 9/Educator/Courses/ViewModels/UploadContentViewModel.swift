

import Foundation
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import Combine

@MainActor
class UploadContentViewModel: ObservableObject {
    @Published var selectedType: ContentType = .video
    @Published var title: String = ""
    @Published var selectedVideoItem: PhotosPickerItem?
    @Published var uploadedFileName: String?
    @Published var uploadedFileSize: String?
    @Published var uploadedFileURL: URL?
    @Published var durationMinutes: String = ""
    @Published var isManualText: Bool = false
    @Published var description: String = ""
    @Published var textContent: String = ""
    
    func handleDocumentSelection(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            // Start accessing security-scoped resource
            guard url.startAccessingSecurityScopedResource() else {
                print("Failed to access security-scoped resource")
                return
            }
            
            defer { url.stopAccessingSecurityScopedResource() }
            
            // Copy to temp directory
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(url.lastPathComponent)
            
            do {
                // Remove existing file if it exists
                if FileManager.default.fileExists(atPath: tempURL.path) {
                    try FileManager.default.removeItem(at: tempURL)
                }
                
                try FileManager.default.copyItem(at: url, to: tempURL)
                
                uploadedFileName = url.lastPathComponent
                uploadedFileURL = tempURL
                
                // Get file size
                let attributes = try FileManager.default.attributesOfItem(atPath: tempURL.path)
                if let fileSize = attributes[.size] as? Int64 {
                    uploadedFileSize = formatFileSize(fileSize)
                }
            } catch {
                print("Error copying file: \(error)")
            }
            
        case .failure(let error):
            print("Error selecting document: \(error)")
        }
    }
    
    func removeFile() {
        uploadedFileName = nil
        uploadedFileSize = nil
        uploadedFileURL = nil
        selectedVideoItem = nil
    }
    
    func createLesson() -> LessonModel? {
        // Validation
        if selectedType == .text {
            guard !title.isEmpty && !description.isEmpty else { return nil }
        } else if isManualText {
             guard !title.isEmpty && !textContent.isEmpty else { return nil }
             // Create a temporary file for the manual text
             let fileName = "\(title.replacingOccurrences(of: " ", with: "_")).txt"
             let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
             do {
                 try textContent.write(to: tempURL, atomically: true, encoding: .utf8)
                 uploadedFileURL = tempURL
                 uploadedFileName = fileName
                 uploadedFileSize = formatFileSize(Int64(textContent.utf8.count))
             } catch {
                 print("Error saving manual text: \(error)")
                 return nil
             }
        } else {
             guard !title.isEmpty else { return nil }
        }
        
        let lessonType: LessonType
        var info: String
        var finalTextContent: String? = nil
        
        switch selectedType {
        case .video:
            lessonType = .video
            info = uploadedFileSize ?? "Video"
        case .pdf:
            lessonType = .pdf
            info = uploadedFileSize ?? "PDF"
        case .text:
            lessonType = .text
            info = "Text Lesson"
            finalTextContent = description
        case .ppt:
            lessonType = .ppt
            info = "Presentation"
        case .quiz:
            lessonType = .quiz
            info = "Quiz"
        }
        
        return LessonModel(
            courseId: UUID(), // Placeholder, overwritten by LessonsViewModel
            title: title,
            type: lessonType,
            info: info,
            subInfo: "Just Now",
            status: "Published",
            contentText: finalTextContent,
            fileURL: uploadedFileURL,
            duration: durationMinutes.isEmpty ? nil : "\(durationMinutes) min"
        )
    }
    
    private func formatFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

extension UploadContentViewModel {
    func loadVideo(from item: PhotosPickerItem?) async {
        guard let item = item else {
            removeFile()
            return
        }
        
        // For video, we need to load the movie file
        if let movie = try? await item.loadTransferable(type: VideoTransferable.self) {
            uploadedFileName = movie.url.lastPathComponent
            uploadedFileURL = movie.url
            
            // Get file size
            if let attributes = try? FileManager.default.attributesOfItem(atPath: movie.url.path),
               let fileSize = attributes[.size] as? Int64 {
                uploadedFileSize = formatFileSize(fileSize)
            }
        }
    }
}

// Helper struct for video transfer
struct VideoTransferable: Transferable {
    let url: URL
    
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(received.file.lastPathComponent)
            
            if FileManager.default.fileExists(atPath: tempURL.path) {
                try FileManager.default.removeItem(at: tempURL)
            }
            
            try FileManager.default.copyItem(at: received.file, to: tempURL)
            return VideoTransferable(url: tempURL)
        }
    }
}
