
import SwiftUI

struct CreateModuleView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel: CreateModuleViewModel
    @Environment(\.dismiss) private var dismiss
    
    var onSave: ((String, String, String) -> Void)?
    
    init(module: ModuleModel? = nil, onSave: ((String, String, String) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: CreateModuleViewModel(module: module))
        self.onSave = onSave
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 24) {
                headerView
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        Text(viewModel.isEditing ? "Update your module details below." : "Create a new learning module to expand your course curriculum.")
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        VStack(spacing: 20) {
                            customTextField(title: "Module Title", placeholder: "e.g., Introduction to Neural Networks", text: $viewModel.title, icon: "pencil")
                            customTextEditor(title: "Module Objective", placeholder: "What will learners achieve in this module?", text: $viewModel.objective)
                        }
                        
                        createButton
                            .padding(.top, 20)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .padding(.top, 20)
        }
        .alert(isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { _ in viewModel.errorMessage = nil }
        )) {
            Alert(
                title: Text("Error"),
                message: Text(viewModel.errorMessage ?? "Unknown error"),
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    private var headerView: some View {
        HStack {
            Text(viewModel.isEditing ? "Edit Module" : "New Module")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .padding(10)
                    .background(themeManager.colors.textPrimary.opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 10)
    }
    
    private func customTextField(title: String, placeholder: String, text: Binding<String>, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(themeManager.colors.textPrimary)
            
            HStack(spacing: 12) {
                ZStack(alignment: .leading) {
                    if text.wrappedValue.isEmpty {
                        Text(placeholder)
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                    TextField("", text: text)
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                
                Image(systemName: icon)
                    .foregroundColor(themeManager.colors.textMuted)
            }
            .padding(16)
            .background(themeManager.colors.inputBackground)
            .cornerRadius(12)
        }
    }
    
    private func customTextEditor(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Spacer()
                
                if title == "Module Objective" {
                    Button(action: {
                        Task {
                            await viewModel.generateAIDescription()
                        }
                    }) {
                        HStack(spacing: 4) {
                            if viewModel.isGeneratingAI {
                                ProgressView()
                                    .tint(themeManager.colors.accentBlue)
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.caption)
                            }
                            Text("AI Assist")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(themeManager.colors.accentBlue.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .disabled(viewModel.title.isEmpty || viewModel.isGeneratingAI)
                    .opacity(viewModel.title.isEmpty ? 0.5 : 1.0)
                }
            }
            
            ZStack(alignment: .topLeading) {
                if text.wrappedValue.isEmpty {
                    Text(placeholder)
                        .foregroundColor(themeManager.colors.textMuted)
                        .padding(.top, 16)
                        .padding(.leading, 12)
                }
                
                TextEditor(text: text)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .padding(12)
                    .frame(height: 120)
                
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: "doc.text")
                            .foregroundColor(themeManager.colors.textMuted)
                            .padding()
                    }
                }
            }
            .background(themeManager.colors.inputBackground)
            .cornerRadius(12)
        }
    }
    
    private var createButton: some View {
        Button(action: {
            viewModel.save()
            onSave?(viewModel.title, viewModel.objective, "Published")
            dismiss()
        }) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text(viewModel.isEditing ? "Save Changes" : "Create Module")
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(themeManager.colors.accentBlue)
            .foregroundColor(.white)
            .cornerRadius(16)
        }
        .opacity(viewModel.isValid ? 1.0 : 0.6)
        .disabled(!viewModel.isValid)
    }
}
