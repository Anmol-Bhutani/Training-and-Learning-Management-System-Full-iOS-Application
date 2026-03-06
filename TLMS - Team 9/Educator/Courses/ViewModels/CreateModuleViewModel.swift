

import Foundation
import SwiftUI
import Combine

@MainActor
class CreateModuleViewModel: ObservableObject {
    @Published var title: String = ""
    @Published var objective: String = ""
    
    let module: ModuleModel?
    var isEditing: Bool {
        module != nil
    }
    
    var isValid: Bool {
        !title.isEmpty && !objective.isEmpty
    }
    
    @Published var isGeneratingAI: Bool = false
    @Published var errorMessage: String?
    
    func generateAIDescription() async {
        guard !title.isEmpty else { return }
        isGeneratingAI = true
        defer { isGeneratingAI = false }
        
        do {
            let aiService = AIServiceFactory.shared.getService()
            let aiObjective = try await aiService.generateDescription(for: title, context: "Learning Module Objective")
            self.objective = aiObjective
        } catch {
            print("AI Generation Error: \(error)")
            errorMessage = "AI generation failed: \(error.localizedDescription)"
        }
    }
    
    init(module: ModuleModel? = nil) {
        self.module = module
        
        if let module = module {
            self.title = module.title
            self.objective = module.objective
        }
    }
    
    func save() {
        // Validation happens in isValid
        // Actual save logic would be handled by parent view's onSave callback
    }
}
