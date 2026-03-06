

import SwiftUI
import Combine

@MainActor
struct CreateQuizView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = CreateQuizViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep = 2
    let courseId: UUID
    let moduleId: UUID
    let educatorId: UUID
    var onSave: ((QuizModel) async -> Void)?
    
    // AI Quiz Generation State
    @State private var showingAIConfig = false
    @State private var isGeneratingAI = false
    @State private var aiError: String?
    @State private var showAIError = false
    
    init(courseId: UUID, moduleId: UUID, educatorId: UUID, onSave: ((QuizModel) async -> Void)? = nil) {
        self.courseId = courseId
        self.moduleId = moduleId
        self.educatorId = educatorId
        self.onSave = onSave
    }
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                headerView
                
                if currentStep == 4 {
                    QuizSettingsView(
                        viewModel: viewModel,
                        educatorID: educatorId,
                        onBack: { withAnimation { currentStep = 2 } },
                        onPublish: {
                            let newQuiz = QuizModel(
                                title: viewModel.quizTitle,
                                description: viewModel.quizDescription,
                                questions: viewModel.questions,
                                timeLimitMinutes: viewModel.timeLimitMinutes,
                                courseId: courseId,
                                moduleId: moduleId
                            )
                            await onSave?(newQuiz)
                            dismiss()
                        }
                    )
                    .environmentObject(themeManager)
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("QUIZ TITLE")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(themeManager.colors.textSecondary)
                                   .tracking(1)
                                
                                TextField("Enter quiz title...", text: $viewModel.quizTitle)
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                    .padding()
                                    .background(themeManager.colors.inputBackground)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                    )
                            }
                            .padding(.horizontal, 20)
                            
                            modeSelector
                            
                            LazyVStack(spacing: 24) {
                                ForEach(Array(viewModel.questions.enumerated()), id: \.element.id) { index, question in
                                    QuestionCardView(
                                        question: $viewModel.questions[index],
                                        index: index + 1,
                                        onDelete: { viewModel.deleteQuestion(at: index) },
                                        onDuplicate: { viewModel.duplicateQuestion(at: index) },
                                        onTypeChange: { newType in viewModel.updateQuestionType(at: index, to: newType) },
                                        onAddOption: { viewModel.addOption(to: index) },
                                        onRemoveOption: { optIndex in viewModel.removeOption(at: optIndex, from: index) },
                                        onToggleCorrect: { optIndex in viewModel.toggleCorrectOption(at: optIndex, in: index) }
                                    )
                                    .environmentObject(themeManager)
                                }
                            }
                            .padding(.horizontal, 20)
                            
                            Button(action: {
                                withAnimation {
                                    viewModel.addQuestion()
                                }
                            }) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add New Question")
                                        .fontWeight(.bold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(themeManager.colors.textPrimary.opacity(0.05))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(themeManager.colors.borderColor, style: StrokeStyle(lineWidth: 1, dash: [5]))
                                )
                            }
                            .padding(.horizontal, 20)
                            
                            Spacer(minLength: 100)
                        }
                    }
                    
                    footerView
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.courseId = courseId
            viewModel.moduleId = moduleId
            viewModel.educatorId = educatorId
        }
        .sheet(isPresented: $showingAIConfig) {
            AIQuizConfigSheet { config in
                generateAIQuiz(config: config)
            }
            .environmentObject(themeManager)
        }
        .alert("AI Generation Error", isPresented: $showAIError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(aiError ?? "Unknown error occurred")
        }
        .overlay {
            if isGeneratingAI {
                ZStack {
                    Color.black.opacity(0.7).ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                        Text("Generating quiz with AI...")
                            .foregroundColor(.white)
                            .font(.headline)
                        Text("This may take a moment")
                            .foregroundColor(.white.opacity(0.7))
                            .font(.subheadline)
                    }
                }
            }
        }
    }
    
    // MARK: - AI Quiz Generation
    
    private func generateAIQuiz(config: AIQuizConfig) {
        Task {
            isGeneratingAI = true
            defer { isGeneratingAI = false }
            
            do {
                // 1. Fetch lessons for this module to get PDF URLs
                let lessons = try await LessonService.shared.fetchLessons(moduleId: moduleId)
                
                // 2. Filter PDF lessons and get their URLs
                let pdfLessons = lessons.filter { $0.type == .pdf && $0.contentURL != nil }
                
                guard !pdfLessons.isEmpty else {
                    aiError = "No PDF lessons found in this module. Please add PDF content first."
                    showAIError = true
                    return
                }
                
                print("📄 Found \(pdfLessons.count) PDF lessons to process")
                
                // 3. Download PDFs from storage
                var localPDFURLs: [URL] = []
                for lesson in pdfLessons {
                    if let urlString = lesson.contentURL {
                        print("⬇️ CreateQuizView: Processing PDF: \(lesson.title)")
                        
                        // Extract path from URL (e.g. "lessonID/file.pdf")
                        // Usually it's everything after "course-content/"
                        var path: String = ""
                        if urlString.contains("course-content/") {
                            path = urlString.components(separatedBy: "course-content/").last ?? ""
                        } else if urlString.contains("authenticated/") {
                            path = urlString.components(separatedBy: "authenticated/").last ?? ""
                        } else {
                            // Try to get at least the last 2 components if it's a storage URL
                            // e.g. https://.../v1/object/public/course-content/ID/file.pdf
                            let components = urlString.components(separatedBy: "/")
                            if components.count >= 2 {
                                path = "\(components[components.count-2])/\(components[components.count-1])"
                            } else {
                                path = URL(string: urlString)?.lastPathComponent ?? ""
                            }
                        }
                        
                        // Clean up path
                        path = path.trimmingCharacters(in: .whitespacesAndNewlines)
                        if path.hasPrefix("/") { path.removeFirst() }
                        
                        print("🔍 CreateQuizView: Extracted storage path: [\(path)] from [\(urlString)]")
                        if let localURL = try await downloadPDFAuthenticated(path: path, originalURL: urlString) {
                            localPDFURLs.append(localURL)
                        }
                    }
                }

                guard !localPDFURLs.isEmpty else {
                    aiError = "Could not download any PDFs from server. Please check your connection and ensure PDFs exist."
                    showAIError = true
                    return
                }
                
                // 4. Extract text from local PDF files
                print("📖 Extracting text from \(localPDFURLs.count) PDFs...")
                let extractedText = try await PDFExtractorService.shared.extractText(from: localPDFURLs)
                
                // Clean up temp files
                for url in localPDFURLs {
                    try? FileManager.default.removeItem(at: url)
                }
                
                guard !extractedText.isEmpty else {
                    aiError = "Could not extract text from the \(pdfLessons.count) PDF(s) found.\n\nPlease ensure your PDFs contain selectable text (not scanned images) and were downloaded correctly."
                    showAIError = true
                    return
                }
                
                print("📝 Extracted \(extractedText.count) characters of text")
                
                // 5. Generate quiz using AI
                print("🤖 Generating quiz with AI...")
                let generatedQuestions = try await AIQuizService.shared.generateQuiz(
                    from: extractedText,
                    config: config
                )
                
                // 6. Add generated questions to viewModel
                await MainActor.run {
                    // Clear existing questions and add AI-generated ones
                    viewModel.questions = generatedQuestions
                    viewModel.quizTitle = "AI Generated Quiz"
                    viewModel.quizDescription = "Quiz generated from module PDFs"
                }
                
                print("✅ AI Quiz generated with \(generatedQuestions.count) questions")
                
            } catch {
                print("❌ AI Quiz generation failed at unexpected step: \(error.localizedDescription)")
                aiError = "Error: \(error.localizedDescription)\n\nThis might be due to a connection issue or a problem with the PDF files."
                showAIError = true
            }
        }
    }
    
    // Helper to download PDF using Supabase SDK
    private func downloadPDFAuthenticated(path: String, originalURL: String) async throws -> URL? {
        print("⬇️ CreateQuizView: Downloading via SDK: \(path)")
        
        do {
            let data = try await LessonService.shared.downloadPDF(path: path)
            
            // Create temp file
            let tempDir = FileManager.default.temporaryDirectory
            let fileName = (path as NSString).lastPathComponent
            let finalFileName = fileName.lowercased().hasSuffix(".pdf") ? fileName : fileName + ".pdf"
            let localURL = tempDir.appendingPathComponent(finalFileName)
            
            try data.write(to: localURL)
            print("📁 CreateQuizView: Saved to \(localURL.path)")
            return localURL
        } catch {
            print("⚠️ CreateQuizView: SDK download failed: \(error.localizedDescription)")
            
            // Fallback to direct URL session if SDK fails
            print("🔄 CreateQuizView: Attempting fallback download for \(originalURL)")
            if let remoteURL = URL(string: originalURL) {
                let (data, response) = try await URLSession.shared.data(from: remoteURL)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    let tempDir = FileManager.default.temporaryDirectory
                    let fileName = remoteURL.lastPathComponent
                    let finalFileName = fileName.lowercased().hasSuffix(".pdf") ? fileName : fileName + ".pdf"
                    let localURL = tempDir.appendingPathComponent(finalFileName)
                    try data.write(to: localURL)
                    print("✅ CreateQuizView: Fallback download successful")
                    return localURL
                }
            }
            return nil
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: {
                if currentStep > 2 {
                    withAnimation { currentStep -= 1 }
                } else {
                    dismiss()
                }
            }) {
                Image(systemName: "arrow.left")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .padding(10)
            }
            
            Spacer()
            
            Text("Create Assessment")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Text("Draft")
                .font(.caption)
                .foregroundColor(themeManager.colors.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(themeManager.colors.textPrimary.opacity(0.1))
                .cornerRadius(4)
        }
        .padding()
        .background(themeManager.colors.background)
    }
    
    private var modeSelector: some View {
        HStack(spacing: 0) {
            Text("Manual Entry")
                .font(.subheadline)
                .fontWeight(.bold)
                .padding(.vertical, 10)
                .padding(.horizontal, 16)
                .background(themeManager.colors.textPrimary.opacity(0.1))
                .foregroundColor(themeManager.colors.textPrimary)
                .cornerRadius(8)
            
            Spacer()
            
            Button(action: {
                showingAIConfig = true
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                    Text("AI Quiz Generator")
                }
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.vertical, 10)
                .padding(.horizontal, 16)
                .foregroundColor(themeManager.colors.accentBlue)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(themeManager.colors.accentBlue.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4]))
                )
            }
        }
        .padding()
        .background(themeManager.colors.inputBackground)
        .cornerRadius(12)
        .padding(.horizontal, 20)
    }
    
    private var footerView: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Total Questions: \(viewModel.totalQuestions)")
                Spacer()
                Text("Total Points: \(viewModel.totalPoints)")
            }
            .font(.caption)
            .foregroundColor(themeManager.colors.textSecondary)
            .padding(.horizontal, 24)
            
            HStack(spacing: 16) {
                Button(action: { dismiss() }) {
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
                
                Button(action: {
                    withAnimation {
                        currentStep = 4
                    }
                }) {
                    HStack {
                        Text("Next Step")
                            .fontWeight(.bold)
                        Image(systemName: "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(themeManager.colors.accentBlue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 20)
        .background(themeManager.colors.background.ignoresSafeArea())
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(themeManager.colors.borderColor),
            alignment: .top
        )
    }
}

struct QuestionCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var question: QuestionModel
    let index: Int
    var onDelete: () -> Void
    var onDuplicate: () -> Void
    var onTypeChange: (QuestionType) -> Void
    var onAddOption: () -> Void
    var onRemoveOption: (Int) -> Void
    var onToggleCorrect: (Int) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerView
            questionInput
            optionsSection
            pointsInput
        }
        .padding(20)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    private var headerView: some View {
        HStack {
            HStack(spacing: 8) {
                Text("\(index)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .frame(width: 24, height: 24)
                    .background(themeManager.colors.accentBlue)
                    .foregroundColor(.white)
                    .cornerRadius(4)
                
                Menu {
                    ForEach(QuestionType.allCases, id: \.self) { type in
                        Button(type.displayName) {
                            onTypeChange(type)
                        }
                    }
                } label: {
                    HStack {
                        Text(question.type.displayName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(themeManager.colors.textPrimary)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                Button(action: onDuplicate) {
                    Image(systemName: "doc.on.doc")
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
        }
    }
    
    private var questionInput: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("QUESTION")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textSecondary)
                .tracking(1)
            
            TextField("Enter question text...", text: $question.text, axis: .vertical)
                .padding()
                .background(themeManager.colors.inputBackground)
                .cornerRadius(8)
                .foregroundColor(themeManager.colors.textPrimary)
        }
    }
    
    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("OPTIONS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .tracking(1)
                
                Spacer()
                
                if question.type == .multipleChoice {
                    Button(action: onAddOption) {
                        Text("+ Add Option")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(themeManager.colors.accentBlue)
                    }
                }
            }
            
            ForEach(Array(question.options.enumerated()), id: \.element.id) { optIndex, option in
                HStack(spacing: 12) {
                    Button(action: { onToggleCorrect(optIndex) }) {
                        Circle()
                            .strokeBorder(option.isCorrect ? themeManager.colors.accentBlue : themeManager.colors.borderColor, lineWidth: 2)
                            .background(Circle().fill(option.isCorrect ? themeManager.colors.accentBlue : Color.clear))
                            .frame(width: 20, height: 20)
                            .overlay(
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 8, height: 8)
                                    .opacity(option.isCorrect ? 1 : 0)
                            )
                    }
                    
                    TextField(question.type == .trueFalse ? option.text : "Enter option...", text: $question.options[optIndex].text, axis: .vertical)
                        .disabled(question.type == .trueFalse)
                        .padding(12)
                        .background(themeManager.colors.inputBackground)
                        .cornerRadius(8)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    if question.type == .multipleChoice {
                        Button(action: { onRemoveOption(optIndex) }) {
                            Image(systemName: "xmark")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                }
            }
        }
    }
    
    private var pointsInput: some View {
        HStack {
            Spacer()
            Text("Points:")
                .font(.subheadline)
                .foregroundColor(themeManager.colors.textSecondary)
            
            TextField("Pts", value: $question.points, formatter: NumberFormatter())
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .frame(width: 50)
                .padding(8)
                .background(themeManager.colors.inputBackground)
                .cornerRadius(6)
                .foregroundColor(themeManager.colors.textPrimary)
        }
    }
}
