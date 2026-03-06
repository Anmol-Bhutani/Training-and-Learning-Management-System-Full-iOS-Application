

import Foundation
import SwiftUI
import PhotosUI
import Combine
import Supabase
import Auth

@MainActor
class CreateCourseViewModel: ObservableObject {
    @Published var title: String = ""
    @Published var description: String = ""
    @Published var category: String = ""
    @Published var level: String = "Beginner"
    @Published var language: String = "English"
    @Published var selectedImageItem: PhotosPickerItem?
    @Published var thumbnailImage: Image?
    
    let categories = Department.allValues
    
    let levels = ["Beginner", "Intermediate", "Advanced"]
    let languages = ["English", "Spanish", "French", "German", "Mandarin"]
    
    var isValid: Bool {
        !title.isEmpty && !description.isEmpty && !category.isEmpty
    }
    
    @Published var isGeneratingAI: Bool = false
    @Published var isSaving: Bool = false
    @Published var errorMessage: String?
    
    private var thumbnailData: Data?

    func generateAIDescription() async {
        guard !title.isEmpty else { return }
        isGeneratingAI = true
        defer { isGeneratingAI = false }
        
        do {
            let context = "Category: \(category), Level: \(level)"
            let aiService = AIServiceFactory.shared.getService()
            let aiDescription = try await aiService.generateDescription(for: title, context: context)
            self.description = aiDescription
        } catch {
            print("AI Generation Error: \(error)")
            errorMessage = "AI generation failed: \(error.localizedDescription)"
        }
    }
    
    func loadThumbnail(from item: PhotosPickerItem?) async {
        guard let item = item else {
            thumbnailImage = nil
            thumbnailData = nil
            return
        }
        
        if let data = try? await item.loadTransferable(type: Data.self),
           let uiImage = UIImage(data: data) {
            thumbnailImage = Image(uiImage: uiImage)
            thumbnailData = data
        }
    }
    
    func saveCourse() async throws -> CourseModel {
        isSaving = true
        defer { isSaving = false }
        
        do {
            let user = try await SupabaseService.shared.client.auth.user()
            
            // Generate ID in advance for thumbnail storage path
            let courseId = UUID()
            var thumbnailUrl: String? = nil
            
            if let data = thumbnailData {
                thumbnailUrl = try await CourseService.shared.uploadThumbnail(courseId: courseId, imageData: data)
            }
            
            let newCourse = CourseModel(
                id: courseId,
                title: title,
                description: description,
                instructor_id: user.id,
                instructor_name_manual: "Instructor", // Should fetch profile name ideally
                level: level,
                duration: "0 weeks", // Placeholder
                category: category,
                thumbnail_url: thumbnailUrl,
                rating: 0,
                match_percentage: 0,
                status: "Draft",
                is_top_match: false,
                created_at: Date()
            )
            
            return try await CourseService.shared.createCourse(newCourse)
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}
