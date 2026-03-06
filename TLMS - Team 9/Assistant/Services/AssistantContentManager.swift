import Foundation
import Combine

class AssistantContentManager: ObservableObject {
    static let shared = AssistantContentManager()
    
    @Published var currentContent: String = ""
    @Published var currentPageTitle: String = ""
    
    private init() {}
    
    func updateContent(title: String, content: String) {
        DispatchQueue.main.async {
            self.currentPageTitle = title
            self.currentContent = content
            print("📝 AssistantContentManager: Updated content for '\(title)'")
        }
    }
    
    func clearContent() {
        DispatchQueue.main.async {
            self.currentPageTitle = ""
            self.currentContent = ""
        }
    }
}
