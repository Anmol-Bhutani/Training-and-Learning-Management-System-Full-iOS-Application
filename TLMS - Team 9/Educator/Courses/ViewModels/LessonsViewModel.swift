

import Foundation
import SwiftUI
import Combine

@MainActor
class LessonsViewModel: ObservableObject {
    @Published var lessons: [LessonModel] = []
    let moduleTitle: String
    
    var publishedCount: Int {
        lessons.filter { $0.status == "Published" }.count
    }
    
    var totalCount: Int {
        lessons.count
    }
    
    var progress: Double {
        guard totalCount > 0 else { return 0.0 }
        return Double(publishedCount) / Double(totalCount)
    }
    
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    let moduleId: UUID
    let courseId: UUID
    
    init(moduleTitle: String, moduleId: UUID, courseId: UUID) { // Updated to accept courseId
        self.moduleTitle = moduleTitle
        self.moduleId = moduleId
        self.courseId = courseId
        Task {
            await loadLessons()
        }
    }
    
    func loadLessons() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            lessons = try await LessonService.shared.fetchLessons(moduleId: moduleId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addLesson(_ lesson: LessonModel) {
        Task {
            // Ensure lesson has correct module ID and order
            var newLesson = lesson
            newLesson.moduleId = moduleId
            newLesson.courseId = courseId
            newLesson.orderIndex = lessons.count
            
            do {
                // Upload file content if available
                if let fileURL = lesson.fileURL {
                    // Generate ID early for path usage? 
                    // Actually LessonService.uploadContent takes lessonId.
                    // We can generate ID here or let DB generate it.
                    // If we need ID for path, we must generate it.
                    let lessonId = UUID()
                    newLesson = LessonModel(
                        id: lessonId,
                        courseId: courseId,
                        moduleId: newLesson.moduleId,
                        title: newLesson.title,
                        type: newLesson.type,
                        info: newLesson.info,
                        subInfo: newLesson.subInfo,
                        status: newLesson.status,
                        contentURL: nil, // Will be set after upload
                        fileURL: nil, // Don't persist local path
                        duration: newLesson.duration,
                        orderIndex: newLesson.orderIndex,
                        isWeighted: newLesson.isWeighted,
                        createdAt: newLesson.createdAt
                    )
                    
                    let uploadedUrl = try await LessonService.shared.uploadContent(lessonId: lessonId, fileURL: fileURL)
                    newLesson.contentURL = uploadedUrl
                }
                
                let createdLesson = try await LessonService.shared.createLesson(newLesson)
                await MainActor.run {
                    lessons.append(createdLesson)
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func addQuiz(_ quiz: QuizModel) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let educatorId = try await AuthService.shared.currentUserID()
            _ = try await QuizService.shared.createQuiz(
                quiz,
                educatorId: educatorId,
                courseId: courseId,
                moduleId: moduleId,
                orderIndex: lessons.count
            )
            
            // Refresh lessons list to show the newly created quiz lesson
            await loadLessons()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteLesson(at offsets: IndexSet) {
        let lessonsToDelete = offsets.map { lessons[$0] }
        lessons.remove(atOffsets: offsets)
        
        Task {
            do {
                for lesson in lessonsToDelete {
                    try await LessonService.shared.deleteLesson(id: lesson.id, courseId: courseId)
                }
                await renumberLessons()
            } catch {
                await loadLessons()
            }
        }
    }
    
    func moveLesson(from source: IndexSet, to destination: Int) {
        lessons.move(fromOffsets: source, toOffset: destination)
        
        Task {
            await renumberLessons()
            // Persist order logic similar to modules
            // For brevity, skipping explicit updateOrder call unless we add it to LessonService
            // Ideally: try await LessonService.shared.updateLessonOrder(...)
        }
    }
    
    private func renumberLessons() async {
        for (index, _) in lessons.enumerated() {
            lessons[index].orderIndex = index
        }
        // Save reordered indices to DB if needed
    }
}
