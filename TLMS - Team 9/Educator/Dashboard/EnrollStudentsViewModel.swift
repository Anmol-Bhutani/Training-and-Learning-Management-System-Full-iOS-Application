
import Foundation
import SwiftUI
import Combine

@MainActor
final class EnrolledStudentsViewModel: ObservableObject {
    @Published var students: [EducatorDashboardService.EnrolledStudent] = []
    @Published var distribution: [BarChartData] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchStudents(courseID: UUID? = nil) async {
        isLoading = true
        errorMessage = nil
        
        do {
            if let courseID = courseID {
                // Fetch specific course details
                let details = try await EducatorDashboardService.shared.fetchCourseDetails(courseID: courseID)
                self.students = details.students
                
                // Map distribution to BarChartData
                let categories = ["0-40", "41-60", "61-80", "81-100"]
                let colors: [Color] = [.red, .orange, .yellow, .green]
                
                self.distribution = zip(details.distribution, zip(categories, colors)).map { (count, tuple) in
                    let (cat, color) = tuple
                    return BarChartData(category: cat, value: count, color: color)
                }
                
            } else {
                // Fetch all students (existing behavior)
                let userID = try await AuthService.shared.currentUserID()
                let fetchedStudents = try await EducatorDashboardService.shared.fetchEnrolledStudents(educatorID: userID)
                self.students = fetchedStudents
                self.distribution = []
            }
        } catch {
            print("Error fetching data: \(error)")
            errorMessage = "Failed to load data"
        }
        
        isLoading = false
    }
}
