
import SwiftUI

struct QuizSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var viewModel: CreateQuizViewModel
    let educatorID: UUID
    var onBack: () -> Void
    var onPublish: () async -> Void
    
    // Loading & Error States
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 24) {
            
            // Top Title
            VStack(alignment: .leading, spacing: 8) {
                Text("Final Review")
                    .font(.title2.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("You're all set. Assign this quiz to your students.")
                    .foregroundColor(themeManager.colors.textSecondary)
                    .font(.subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
 
            Spacer()
 
            // Action Buttons
            HStack(spacing: 16) {
 
                // BACK BUTTON
                Button(action: onBack) {
                    Text("Back")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.textPrimary.opacity(0.05))
                        .foregroundColor(themeManager.colors.textPrimary)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                }
                .disabled(isSaving)
 
                // PUBLISH BUTTON
                Button {
                    Task {
                        isSaving = true
                        print("📩 Saving Quiz...")
                        await onPublish()
                        isSaving = false
                    }
                } label: {
                    HStack {
                        if isSaving {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                            Text("Saving...")
                                .fontWeight(.bold)
                        } else {
                            Text("Assign Assessment")
                                .fontWeight(.bold)
                            Image(systemName: "checkmark.circle.fill")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isSaving ? themeManager.colors.accentBlue.opacity(0.6) : themeManager.colors.accentBlue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isSaving)
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 40)
        .background(themeManager.colors.background.ignoresSafeArea())
        .alert("Save Failed", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
}
