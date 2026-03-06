import SwiftUI
import Combine

class AdminNavigationState: ObservableObject {
    @Published var selectedTab: Int = 0
    @Published var selectedCourseFilter: Int = 0 
    @Published var selectedCourse: AdminCourseModel? = nil
    
    init(selectedTab: Int = 0) {
        self.selectedTab = selectedTab
    }
    
    func navigateToPendingCourses() {
        selectedTab = 2 // Courses Tab
        selectedCourseFilter = 1 // Pending Filter
    }
}
