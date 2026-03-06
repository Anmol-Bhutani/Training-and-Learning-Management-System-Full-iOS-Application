import SwiftUI
import Combine

class AssistantNavigationManager: ObservableObject {
    static let shared = AssistantNavigationManager()
    
    @Published var learnerTab: Int = 0
    @Published var educatorTab: Int = 0
    @Published var adminTab: Int = 0
    @Published var selectedCourse: CourseModel? = nil
    
    // Destinations for easier reference
    enum Destination: String, Codable {
        // Learner
        case learnerDashboard, learnerNewCourses, learnerMyCourses, learnerProfile
        // Educator
        case educatorDashboard, educatorCourses, educatorCommunity, educatorProfile
        // Admin
        case adminDashboard, adminUsers, adminCourses, adminProfile
    }
    
    func navigate(to destination: Destination) {
        DispatchQueue.main.async {
            switch destination {
            case .learnerDashboard: self.learnerTab = 0
            case .learnerNewCourses: self.learnerTab = 1
            case .learnerMyCourses: self.learnerTab = 2
            case .learnerProfile: self.learnerTab = 3
                
            case .educatorDashboard: self.educatorTab = 0
            case .educatorCourses: self.educatorTab = 1
            case .educatorCommunity: self.educatorTab = 2
            case .educatorProfile: self.educatorTab = 3
                
            case .adminDashboard: self.adminTab = 0
            case .adminUsers: self.adminTab = 1
            case .adminCourses: self.adminTab = 2
            case .adminProfile: self.adminTab = 3
            }
        }
    }
}
