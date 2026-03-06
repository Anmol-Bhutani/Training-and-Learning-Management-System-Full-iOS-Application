

import Foundation
import Combine
import Supabase
import Auth

@MainActor
final class CourseCurriculumViewModel: ObservableObject {
    @Published var modules: [ModuleWithLessons] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentProgress: Int = 0 
    
    private let moduleService = ModuleService.shared
    private let lessonService = LessonService.shared
    private let client = SupabaseService.shared.client
    
    struct ModuleWithLessons: Identifiable {
        let id: UUID
        let title: String
        let orderIndex: Int
        var lessons: [LessonModel] = []
    }
    
    func fetchCurriculum(courseId: UUID, progress: Int) async {
        isLoading = true
        errorMessage = nil
        self.currentProgress = progress
        
        do {
            let dbModules = try await moduleService.fetchModules(courseId: courseId)
            
            var results: [ModuleWithLessons] = []
            
            await withTaskGroup(of: ModuleWithLessons?.self) { group in
                for module in dbModules {
                    group.addTask {
                        do {
                            let lessons = try await self.lessonService.fetchLessons(moduleId: module.id)
                            return ModuleWithLessons(
                                id: module.id,
                                title: module.title,
                                orderIndex: module.orderIndex,
                                lessons: lessons
                            )
                        } catch {
                            print("❌ CourseCurriculumViewModel: Failed to load lessons for module \(module.id): \(error)")
                            dump(error)
                            return nil
                        }
                    }
                }
                
                for await result in group {
                    if let m = result {
                        results.append(m)
                    }
                }
            }
            
            self.modules = results.sorted(by: { $0.orderIndex < $1.orderIndex })
            
        } catch {
            errorMessage = "Failed to load curriculum."
        }
        
        isLoading = false
    }

    func updateProgress(courseId: UUID, lessonIndex: Int, totalLessons: Int) async -> Bool {
        guard totalLessons > 0 else { return false }
        
        let newProgress = Double(lessonIndex + 1) / Double(totalLessons) * 100.0
        print("📝 Updating progress: lesson \(lessonIndex + 1)/\(totalLessons) = \(newProgress)%")

        do {
            let session = try await client.auth.session
            let userID = session.user.id

            struct ProgressUpdate: Encodable {
                let progress: Double
                let last_accessed: String
            }

            try await client
                .from("course_enrollments")
                .update(ProgressUpdate(progress: newProgress, last_accessed: Date().ISO8601Format()))
                .eq("user_id", value: userID)
                .eq("course_id", value: courseId)
                .execute()
            
            print("✅ Progress updated successfully in database")
            
            await MainActor.run {
                self.currentProgress = Int(newProgress)
                print("✅ Local currentProgress updated to: \(self.currentProgress)%")
            }
            return true
        } catch {
            print("❌ Progress update failed: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            return false
        }
    }
}
