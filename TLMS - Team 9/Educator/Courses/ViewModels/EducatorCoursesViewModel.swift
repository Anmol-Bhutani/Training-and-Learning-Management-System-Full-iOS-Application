

import Foundation
import SwiftUI
import Combine
import Supabase
import Auth

@MainActor
class EducatorCoursesViewModel: ObservableObject {
    @Published var courses: [CourseModel] = [] // Ensure courses is initialized
    @Published var searchText: String = ""
    @Published var selectedTab: CourseTab = .active
    @Published var isLoading: Bool = false
    @Published var learnerCounts: [UUID: Int] = [:]
    
    enum CourseTab: String, CaseIterable {
        case draft = "Draft"
        case pending = "Pending"
        case active = "Active"
        case others = "Others"
    }
    
    var filteredCourses: [CourseModel] {
        var filtered = courses
        
        switch selectedTab {
        case .draft:
            filtered = filtered.filter { $0.status.lowercased() == "draft" }
        case .pending:
            filtered = filtered.filter { $0.status.lowercased() == "pending" }
        case .active:
            filtered = filtered.filter { $0.status.lowercased() == "active" }
        case .others:
            filtered = filtered.filter { 
                let s = $0.status.lowercased()
                return s != "draft" && s != "pending" && s != "active"
            }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
        }
        
        return filtered
    }
    
    init() {
        courses = [] // Initialize courses to an empty array in the initializer
        Task {
            await loadCourses()
        }
    }
    
    func loadCourses() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Retrieve current user ID from AuthService or Session
            let user = try await SupabaseService.shared.client.auth.user()
            courses = try await CourseService.shared.fetchEducatorCourses(educatorId: user.id)
            
            // Fetch enrollment counts in parallel
            await fetchEnrollmentCounts()
        } catch {
            print("Error loading courses: \(error)")
        }
    }
    
    private func fetchEnrollmentCounts() async {
        await withTaskGroup(of: (UUID, Int).self) { group in
            for course in courses {
                group.addTask {
                    do {
                        let count = try await CourseService.shared.getEnrollmentCount(courseId: course.id)
                        return (course.id, count)
                    } catch {
                        print("Error fetching count for \(course.id): \(error)")
                        return (course.id, 0)
                    }
                }
            }
            
            for await (id, count) in group {
                learnerCounts[id] = count
            }
        }
    }
    
    func addCourse(_ course: CourseModel) {
        // This is now purely for UI optimism, or we can reload
        courses.insert(course, at: 0)
    }
    
    func deleteCourse(_ course: CourseModel) {
        Task {
            do {
                try await CourseService.shared.deleteCourse(id: course.id)
                courses.removeAll { $0.id == course.id }
            } catch {
                print("Error deleting course: \(error)")
            }
        }
    }
    
    func archiveCourse(_ course: CourseModel) {
        Task {
            do {
                var updatedCourse = course
                updatedCourse.status = "archived"
                try await CourseService.shared.updateCourse(updatedCourse)
                if let index = courses.firstIndex(where: { $0.id == course.id }) {
                    courses[index] = updatedCourse
                }
            } catch {
                print("Error archiving course: \(error)")
            }
        }
    }
    
    func requestUnsuspend(_ course: CourseModel) {
        Task {
            do {
                var updatedCourse = course
                updatedCourse.status = "unsuspend_requested"
                try await CourseService.shared.updateCourse(updatedCourse)
                if let index = courses.firstIndex(where: { $0.id == course.id }) {
                    courses[index] = updatedCourse
                }
                
                // Notify admins
                try await NotificationService.shared.createNotification(
                    title: "Unsuspend Request",
                    message: "Educator \(updatedCourse.instructorName) has requested to unsuspend \"\(course.title)\".",
                    type: .courseUpdate,
                    referenceId: course.id
                )
            } catch {
                print("Error requesting unsuspend: \(error)")
            }
        }
    }
    
    func activateCourse(_ course: CourseModel) {
        Task {
            do {
                var updatedCourse = course
                updatedCourse.status = "active"
                try await CourseService.shared.updateCourse(updatedCourse)
                if let index = courses.firstIndex(where: { $0.id == course.id }) {
                    courses[index] = updatedCourse
                }
            } catch {
                print("Error activating course: \(error)")
            }
        }
    }
    
    func getCounts(for course: CourseModel) -> String {
        return course.duration.isEmpty ? "No content yet" : course.duration
    }
    
    func getLearnerCount(for course: CourseModel) -> Int {
        return learnerCounts[course.id] ?? 0
    }
}
