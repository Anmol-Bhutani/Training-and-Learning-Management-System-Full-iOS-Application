
import SwiftUI
import QuickLook

@MainActor
struct LessonsView: View {
    @StateObject private var viewModel: LessonsViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @State private var showingUploadSheet = false
    @State private var showingCreateQuiz = false
    @State private var isEditing = false
    @State private var previewURL: URL?
    @State private var showingError = false
    @State private var showingGenericError = false
    @State private var selectedQuiz: LessonModel?
    @State private var educatorId: UUID?
    
    init(moduleTitle: String, moduleId: UUID, courseId: UUID) {
        _viewModel = StateObject(wrappedValue: LessonsViewModel(moduleTitle: moduleTitle, moduleId: moduleId, courseId: courseId))
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                headerView
                
                List {
                    Section {
                        ForEach(viewModel.lessons) { lesson in
                            Button(action: {
                                handleLessonTap(lesson)
                            }) {
                                LessonRowView(lesson: lesson)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        }
                        .onMove(perform: viewModel.moveLesson)
                        .onDelete(perform: viewModel.deleteLesson)
                    } header: {
                        EmptyView()
                    } footer: {
                        dropZone
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 20, trailing: 20))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(themeManager.colors.background)
                .environment(\.editMode, .constant(isEditing ? .active : .inactive))
                .animation(.default, value: isEditing)
                
                addLessonButton
            }
        }
        .quickLookPreview($previewURL)
        .alert("File Not Found", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("The file for this lesson could not be found. Try uploading a new lesson.")
        }
        .alert("Error", isPresented: $showingGenericError) {
             Button("OK", role: .cancel) {
                 viewModel.errorMessage = nil
             }
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred.")
        }
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showingUploadSheet) {
            UploadContentView { newLesson in
                viewModel.addLesson(newLesson)
            }
            .environmentObject(themeManager)
        }
        .fullScreenCover(isPresented: $showingCreateQuiz) {
            if let educatorId = educatorId {
                CreateQuizView(courseId: viewModel.courseId, moduleId: viewModel.moduleId, educatorId: educatorId) { newQuiz in
                    await viewModel.addQuiz(newQuiz)
                }
                .environmentObject(themeManager)
            } else {
                ProgressView("Loading...")
                    .onAppear {
                        Task {
                            educatorId = try? await AuthService.shared.currentUserID()
                        }
                    }
            }
        }
        .onChange(of: viewModel.errorMessage) { newValue in
            if let error = newValue, !error.isEmpty {
                showingGenericError = true
            }
        }
        .onAppear {
            Task {
                educatorId = try? await AuthService.shared.currentUserID()
            }
        }
        .fullScreenCover(item: $selectedQuiz) { lesson in
            educatorQuizPreview(for: lesson)
        }
    }
    
    private func handleLessonTap(_ lesson: LessonModel) {
        if lesson.type == .quiz {
            selectedQuiz = lesson
        } else if let url = lesson.fileURL {
            previewURL = url
        } else if let contentURL = lesson.contentURL, let url = URL(string: contentURL) {
            previewURL = url
        } else {
            showingError = true
        }
    }
    
    @ViewBuilder
    private func educatorQuizPreview(for lesson: LessonModel) -> some View {
        if let quizId = lesson.quizId {
            EducatorQuizPreviewView(quizId: quizId, title: lesson.title)
        } else {
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.largeTitle)
                    .foregroundColor(.orange)
                Text("Quiz ID missing for this lesson.")
                    .foregroundColor(.white)
                Button("Close") { selectedQuiz = nil }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.background.ignoresSafeArea())
        }
    }
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            VStack(spacing: 2) {
                Text("COURSE BUILDER")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .tracking(1)
                
                Text(viewModel.moduleTitle)
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)
            }
            
            Spacer()
            
            Button(isEditing ? "Done" : "Edit") {
                withAnimation {
                    isEditing.toggle()
                }
            }
            .font(.subheadline)
            .fontWeight(.bold)
            .foregroundColor(themeManager.colors.accentBlue)
        }
        .padding()
        .background(themeManager.colors.background)
    }
    
    private var dropZone: some View {
        RoundedRectangle(cornerRadius: 24)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6]))
            .foregroundColor(themeManager.colors.borderColor)
            .frame(height: 80)
            .overlay(
                Text("DROP HERE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .tracking(2)
            )
            .padding(.top, 10)
    }
    
    private var addLessonButton: some View {
        VStack(spacing: 12) {
            Button(action: {
                showingCreateQuiz = true
            }) {
                HStack {
                    Image(systemName: "checklist")
                    Text("Create Quiz")
                }
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textPrimary)
                .frame(maxWidth: .infinity)
                .padding()
                .background(themeManager.colors.cardBackground)
                .cornerRadius(30)
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(themeManager.colors.accentBlue, lineWidth: 1)
                )
            }
            
            Button(action: {
                showingUploadSheet = true
            }) {
                HStack {
                    Image(systemName: "plus")
                    Text("Add New Lesson")
                }
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(themeManager.colors.accentBlue)
                .cornerRadius(30)
            }
        }
        .padding(20)
        .background(themeManager.colors.background.opacity(0.9))
    }
}
