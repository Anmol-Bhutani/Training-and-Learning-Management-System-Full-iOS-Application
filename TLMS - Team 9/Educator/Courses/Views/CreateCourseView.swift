

import SwiftUI
import PhotosUI

struct CreateCourseView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = CreateCourseViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var onSave: ((CourseModel) -> Void)?
    
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    headerView
                    
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 24) {
                            stepIndicator
                            thumbnailSection
                            
                            VStack(spacing: 20) {
                                customTextField(title: "Course Title", placeholder: "e.g. Advanced Machine Learning", text: $viewModel.title, icon: "pencil")
                                categoryPicker
                                customTextEditor(title: "Description", placeholder: "What will learners learn in this course?\nOutline the key objectives and requirements...", text: $viewModel.description)
                            }
                            
                            nextButton
                                .padding(.top, 20)
                                .padding(.bottom, 40)
                        }
                        .padding(.horizontal, 24)
                    }
                }
            }
        }
        .navigationBarHidden(true)
    }
    
    private var headerView: some View {
        HStack {
            Button("Cancel") {
                dismiss()
            }
            .foregroundColor(themeManager.colors.textPrimary.opacity(0.7))
            
            Spacer()
            
            Text("New Course")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Button("Cancel") {}.opacity(0).disabled(true)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
    }
    
    private var stepIndicator: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("STEP 1 OF 3")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(themeManager.colors.accentPurple)
                .tracking(1)
            
            Text("Course Details")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Text("Fill in the basic information to get started.")
                .font(.body)
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding(.top, 10)
    }
    
    @MainActor
    private var thumbnailSection: some View {
        VStack(spacing: 0) {
            PhotosPicker(selection: $viewModel.selectedImageItem, matching: .images) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                        .foregroundColor(themeManager.colors.textPrimary.opacity(0.15))
                        .background(themeManager.colors.textPrimary.opacity(0.02))
                        .frame(height: 200)
                    
                    if let image = viewModel.thumbnailImage {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(themeManager.colors.inputBackground)
                                    .frame(width: 60, height: 60)
                                
                                Image(systemName: "camera.fill")
                                    .font(.title2)
                                    .foregroundColor(themeManager.colors.accentPurple)
                            }
                            
                            VStack(spacing: 4) {
                                Text("Upload Course Thumbnail")
                                    .font(.headline)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                
                                Text("Recommended 16:9 (1280×720px)")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textMuted)
                            }
                        }
                    }
                }
            }
        }
        .onChange(of: viewModel.selectedImageItem) { _, newItem in
            Task {
                await viewModel.loadThumbnail(from: newItem)
            }
        }
    }
    
    private func customTextField(title: String, placeholder: String, text: Binding<String>, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(themeManager.colors.textPrimary.opacity(0.8))
            
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(themeManager.colors.textPrimary.opacity(0.3))
                
                ZStack(alignment: .leading) {
                    if text.wrappedValue.isEmpty {
                        Text(placeholder)
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                    TextField("", text: text)
                        .foregroundColor(themeManager.colors.textPrimary)
                }
            }
            .padding(16)
            .background(themeManager.colors.inputBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            )
        }
    }
    
    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Department")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(themeManager.colors.textPrimary.opacity(0.8))
            
            Menu {
                ForEach(viewModel.categories, id: \.self) { category in
                    Button(action: {
                        viewModel.category = category
                    }) {
                        Text(category)
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "square.grid.2x2.fill")
                        .foregroundColor(themeManager.colors.textPrimary.opacity(0.3))
                    
                    Text(viewModel.category.isEmpty ? "Select a department" : viewModel.category)
                        .foregroundColor(viewModel.category.isEmpty ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textPrimary.opacity(0.3))
                }
                .padding(16)
                .background(themeManager.colors.inputBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
        }
    }
    
    private func customTextEditor(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(themeManager.colors.textPrimary.opacity(0.8))
                
                Spacer()
                
                if title == "Description" {
                    Button(action: {
                        Task {
                            await viewModel.generateAIDescription()
                        }
                    }) {
                        HStack(spacing: 4) {
                            if viewModel.isGeneratingAI {
                                ProgressView()
                                    .tint(themeManager.colors.accentPurple)
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.caption)
                            }
                            Text("AI Assist")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(themeManager.colors.accentPurple)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(themeManager.colors.accentPurple.opacity(0.1))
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
                        .padding(.leading, 16)
                }
                
                TextEditor(text: text)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .padding(12)
                    .frame(height: 140)
            }
            .background(themeManager.colors.inputBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            )
        }
    }
    
    private var nextButton: some View {
        Button(action: {
            Task {
                do {
                    let course = try await viewModel.saveCourse()
                    onSave?(course)
                    dismiss()
                } catch {
                    // Error is handled by viewModel.errorMessage and alert
                }
            }
        }) {
            HStack {
                if viewModel.isSaving {
                    ProgressView()
                        .tint(.white)
                        .padding(.trailing, 8)
                }
                
                Text(viewModel.isSaving ? "Creating..." : "Create Course")
                    .fontWeight(.bold)
                
                if !viewModel.isSaving {
                    Image(systemName: "checkmark.circle.fill")
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                themeManager.colors.accentBlue
            )
            .foregroundColor(.white)
            .cornerRadius(16)
            .shadow(color: themeManager.colors.accentBlue.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .opacity((viewModel.isValid && !viewModel.isSaving) ? 1.0 : 0.6)
        .disabled(!viewModel.isValid || viewModel.isSaving)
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
}
