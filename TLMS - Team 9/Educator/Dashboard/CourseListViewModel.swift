
import Foundation
import SwiftUI
import Combine

@MainActor
final class CourseListViewModel: ObservableObject {
    @Published var courses: [EducatorDashboardService.CourseStats] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchCourses() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let userID = try await AuthService.shared.currentUserID()
            let fetchedCourses = try await EducatorDashboardService.shared.fetchCourses(educatorID: userID)
            self.courses = fetchedCourses
        } catch {
            print("Error fetching courses: \(error)")
            errorMessage = "Failed to load courses"
        }
        
        isLoading = false
    }
}
