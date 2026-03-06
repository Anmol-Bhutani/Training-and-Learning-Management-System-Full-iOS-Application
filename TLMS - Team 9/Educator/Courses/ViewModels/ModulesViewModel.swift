
import Foundation
import SwiftUI
import Combine

@MainActor
class ModulesViewModel: ObservableObject {
    @Published var modules: [ModuleModel] = []
    let course: CourseModel
    
    var totalModules: Int {
        modules.count
    }
    
    var totalLessons: Int {
        modules.reduce(0) { $0 + $1.lessonCount }
    }
    
    var totalDuration: String {
        // Simple calculation based on module durations
        let totalMinutes = modules.reduce(0) { total, module in
            let minutes = Int(module.duration.replacingOccurrences(of: " min", with: "")) ?? 0
            return total + minutes
        }
        
        if totalMinutes < 60 {
            return "\(totalMinutes) min"
        } else {
            let hours = totalMinutes / 60
            return "\(hours)h \(totalMinutes % 60)m"
        }
    }
    
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    @Published var showSuccessAlert: Bool = false
    @Published var successMessage: String = ""
    
    init(course: CourseModel) {
        self.course = course
        print("🐛 ModulesViewModel: Init for course \(course.id)")
        Task {
            await loadModules()
        }
    }
    
    func loadModules() async {
        print("🐛 ModulesViewModel: Loading modules for course \(course.id)")
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Fetch modules
            print("🐛 ModulesViewModel: Fetching modules from DB...")
            var fetchedModules = try await ModuleService.shared.fetchModules(courseId: course.id)
            print("🐛 ModulesViewModel: Fetched \(fetchedModules.count) modules. Fetching lessons stats...")
            
            // Fetch all lessons for the course to aggregate stats
            let allLessons = try await LessonService.shared.fetchLessons(courseId: course.id)
            print("🐛 ModulesViewModel: Fetched \(allLessons.count) lessons for aggregation.")
            
            // Map lessons to modules
            let lessonsByModule = Dictionary(grouping: allLessons, by: { $0.moduleId })
            
            // Calculate stats for each module
            for index in fetchedModules.indices {
                let moduleId = fetchedModules[index].id
                let moduleLessons = lessonsByModule[moduleId] ?? []
                
                fetchedModules[index].lessonCount = moduleLessons.count
                
                // Calculate total duration
                let totalMinutes = moduleLessons.reduce(0) { total, lesson in
                    // Parse "X min" -> Int
                    guard let durationStr = lesson.duration else { return total }
                    let digits = durationStr.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                    return total + (Int(digits) ?? 0)
                }
                
                fetchedModules[index].duration = "\(totalMinutes) min"
            }
            
            modules = fetchedModules
            print("🐛 ModulesViewModel: Modules loaded and stats updated.")
            
        } catch {
            print("🐛 ModulesViewModel: Error loading modules - \(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }
    }
    
    func addModule(title: String, objective: String, status: String) {
        print("🐛 ModulesViewModel: Adding module '\(title)'")
        let newModule = ModuleModel(
            courseId: course.id,
            title: title,
            objective: objective,
            number: modules.count + 1,
            orderIndex: modules.count,
            status: status,
            lessonCount: 0,
            duration: "0 min",
            createdAt: Date()
        )
        
        // Optimistic Update: Add immediately to UI
        modules.append(newModule)
        
        Task {
            do {
                print("🐛 ModulesViewModel: Creating module in DB...")
                let _ = try await ModuleService.shared.createModule(newModule)
                print("🐛 ModulesViewModel: Module created successfully.")
                await MainActor.run {
                    successMessage = "Module added successfully!"
                    showSuccessAlert = true
                }
            } catch {
                print("🐛 ModulesViewModel: Failed to create module - \(error.localizedDescription)")
                await MainActor.run {
                    // Rollback on failure
                    if let index = modules.firstIndex(where: { $0.id == newModule.id }) {
                        modules.remove(at: index)
                    }
                    errorMessage = "Failed to create module: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func updateModule(id: UUID, title: String, objective: String, status: String) {
        print("🐛 ModulesViewModel: Updating module \(id)")
        guard let index = modules.firstIndex(where: { $0.id == id }) else { return }
        
        var updatedModule = modules[index]
        updatedModule.title = title
        updatedModule.objective = objective
        updatedModule.status = status
        
        Task {
            do {
                print("🐛 ModulesViewModel: Saving module update to DB...")
                try await ModuleService.shared.updateModule(updatedModule)
                print("🐛 ModulesViewModel: Module update saved.")
                await MainActor.run {
                    modules[index] = updatedModule
                }
            } catch {
                print("🐛 ModulesViewModel: Module update failed - \(error.localizedDescription)")
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func deleteModule(at offsets: IndexSet) {
        // Optimistic delete
        let modulesToDelete = offsets.map { modules[$0] }
        print("🐛 ModulesViewModel: Deleting \(modulesToDelete.count) modules at offsets: \(offsets)")
        modules.remove(atOffsets: offsets)
        
        Task {
            do {
                for module in modulesToDelete {
                    print("🐛 ModulesViewModel: Deleting module \(module.id) from DB...")
                    try await ModuleService.shared.deleteModule(id: module.id)
                }
                // Renumber logic should eventually be handled generally or server-side
                await renumberModules()
            } catch {
                print("🐛 ModulesViewModel: Delete failed - \(error.localizedDescription)")
                // Revert or show error
                await loadModules()
            }
        }
    }
    
    func deleteModule(id: UUID) {
        guard let index = modules.firstIndex(where: { $0.id == id }) else { return }
        let moduleToDelete = modules[index]
        print("🐛 ModulesViewModel: Deleting module \(id)")
        modules.remove(at: index)
        
        Task {
            do {
                print("🐛 ModulesViewModel: Deleting module \(id) from DB...")
                try await ModuleService.shared.deleteModule(id: moduleToDelete.id)
                await renumberModules()
            } catch {
                print("🐛 ModulesViewModel: Delete failed - \(error.localizedDescription)")
                await loadModules()
            }
        }
    }
    
    func moveModule(from source: IndexSet, to destination: Int) {
        print("🐛 ModulesViewModel: Moving module...")
        modules.move(fromOffsets: source, toOffset: destination)
        
        Task {
            await renumberModules()
            
            // Persist new order
            let updates = modules.enumerated().map { (id: $1.id, index: $0) }
            do {
                print("🐛 ModulesViewModel: Saving new order to DB...")
                try await ModuleService.shared.updateModuleOrder(updates: updates)
                print("🐛 ModulesViewModel: Order saved.")
            } catch {
                print("🐛 ModulesViewModel: Failed to save order - \(error.localizedDescription)")
                errorMessage = "Failed to save order"
            }
        }
    }
    
    private func renumberModules() async {
        for (index, _) in modules.enumerated() {
            modules[index].number = index + 1
            modules[index].orderIndex = index
        }
    }
    
    func submitCourseForReview() {
        print("🐛 ModulesViewModel: Attempting to submit course for review...")
        guard !modules.isEmpty else {
            print("🐛 ModulesViewModel: Submission failed - No modules.")
            errorMessage = "Cannot submit an empty course. Add at least one module."
            return
        }
        
        guard modules.contains(where: { $0.lessonCount > 0 }) else {
            print("🐛 ModulesViewModel: Submission failed - No content.")
            errorMessage = "Course must have content. Add lessons to your modules."
            return
        }
        
        // Update course status to pending
        Task {
            var updatedCourse = course
            updatedCourse.status = "pending"
            print("🐛 ModulesViewModel: Updating course status to 'pending' in DB...")
            do {
                try await CourseService.shared.updateCourseStatus(id: updatedCourse.id, status: "pending")
                print("🐛 ModulesViewModel: Course submitted successfully.")
                
                // Create a notification for admins
                try await NotificationService.shared.createNotification(
                    title: "New Course Approval",
                    message: "Course \"\(updatedCourse.title)\" has been submitted for review.",
                    type: .courseApproval,
                    referenceId: updatedCourse.id
                )
                
                await MainActor.run {
                    successMessage = "Course submitted for review successfully!"
                    showSuccessAlert = true
                }
            } catch {
                print("🐛 ModulesViewModel: Submission failed - \(error.localizedDescription)")
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}
