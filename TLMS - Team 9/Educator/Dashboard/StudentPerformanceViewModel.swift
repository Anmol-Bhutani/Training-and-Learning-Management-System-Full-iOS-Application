
import Foundation
import SwiftUI
import Combine

@MainActor
final class StudentPerformanceViewModel: ObservableObject {
    @Published var stats: EducatorDashboardService.StudentPerformanceStats?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let studentID: String // UUID string
    let courseID: String? // UUID string
    
    // We pass String and convert to UUID here to handle navigation parameters easily
    init(studentID: String, courseID: UUID?) {
        self.studentID = studentID
        self.courseID = courseID?.uuidString
    }
    
    func loadPerformance() async {
        guard let courseIDString = courseID,
              let sUUID = UUID(uuidString: studentID),
              let cUUID = UUID(uuidString: courseIDString) else {
            errorMessage = "Invalid Student or Course ID"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let data = try await EducatorDashboardService.shared.fetchStudentPerformance(studentID: sUUID, courseID: cUUID)
            self.stats = data
        } catch {
            print("Error loading student performance: \(error)")
            errorMessage = "Failed to load performance data"
        }
        
        isLoading = false
    }
}
