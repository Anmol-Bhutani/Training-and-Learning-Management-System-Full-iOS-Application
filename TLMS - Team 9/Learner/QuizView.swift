

import SwiftUI

struct QuizView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject var viewModel = QuizViewModel()
    let quizId: UUID
    let courseTitle: String
    var lessonIndex: Int = 0
    var totalLessons: Int = 1
    var onCompletion: (() -> Void)?
    var onNavigateToNext: (() -> Void)? = nil
    var onNavigateToPrevious: (() -> Void)? = nil
    
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()

            if viewModel.isLoading {
                ProgressView()
                    .tint(themeManager.colors.accentBlue)
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 16) {
                    Text("😕")
                        .font(.system(size: 40))
                    Text(error)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Button("Retry") {
                        Task { await viewModel.fetchQuiz(id: quizId) }
                    }
                    .foregroundColor(themeManager.colors.accentBlue)
                }
            } else if viewModel.hasAlreadyAttempted {
                alreadyAttemptedView
            } else if viewModel.isFinished {
                quizResultView
            } else if let quiz = viewModel.quiz {
                quizContentView(quiz: quiz)
            }
        }
        .navigationBarHidden(true)
        .task {
            await viewModel.fetchQuiz(id: quizId)
        }
    }
    
    // MARK: - QUIZ CONTENT
    private func quizContentView(quiz: QuizModel) -> some View {
        VStack(spacing: 0) {
            // TOP BAR
            quizHeader(quiz: quiz)
            
            // PROGRESS
            quizProgressBar(quiz: quiz)
            
            // CONTENT
            ScrollView(showsIndicators: false) {
                if let question = viewModel.currentQuestion {
                    VStack(alignment: .leading, spacing: 28) {
                        Text(question.text)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(themeManager.colors.textPrimary)
                            .padding(.top, 16)

                        VStack(spacing: 14) {
                            ForEach(Array(question.options.enumerated()), id: \.element.id) { index, option in
                                let idLabel = String(UnicodeScalar(UInt8(65 + index))) // A, B, C...
                                optionCell(
                                    id: idLabel,
                                    text: option.text,
                                    selected: viewModel.selectedOptionIds[question.id] == option.id,
                                    onSelect: {
                                        viewModel.selectOption(questionId: question.id, optionId: option.id)
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 140)
                }
            }

            // BOTTOM ACTIONS
            quizNavigationButtons
        }
    }
    
    private func quizHeader(quiz: QuizModel) -> some View {
        HStack {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Exit")
                }
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(themeManager.colors.accentBlue)
            }

            Spacer()

            Text(viewModel.quiz?.title ?? courseTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "timer")
                Text(viewModel.remainingTimeFormatted)
                    .monospacedDigit()
            }
            .font(.system(size: 14))
            .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
    
    private func quizProgressBar(quiz: QuizModel) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("QUESTION \(String(format: "%02d", viewModel.currentQuestionIndex + 1)) OF \(String(format: "%02d", quiz.questions.count))")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)

                Spacer()

                Text("\(Int(viewModel.progress * 100))% COMPLETE")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(themeManager.colors.accentBlue)
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(themeManager.colors.textPrimary.opacity(0.1))
                    .frame(height: 6)

                GeometryReader { geo in
                    Capsule()
                        .fill(themeManager.colors.accentBlue)
                        .frame(width: geo.size.width * viewModel.progress, height: 6)
                }
                .frame(height: 6)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 12)
    }
    
    private func optionCell(id: String, text: String, selected: Bool, onSelect: @escaping () -> Void) -> some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(selected ? themeManager.colors.accentBlue : Color.clear)
                        .frame(width: 34, height: 34)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(selected ? Color.clear : themeManager.colors.borderColor, lineWidth: 1)
                        )

                    Text(id)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(selected ? .white : themeManager.colors.textSecondary)
                }

                Text(text)
                    .font(.system(size: 16, weight: selected ? .semibold : .medium))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer()

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(selected ? themeManager.colors.accentBlue.opacity(0.1) : themeManager.colors.textPrimary.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(selected ? themeManager.colors.accentBlue : themeManager.colors.borderColor, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var quizNavigationButtons: some View {
        VStack {
            if let quiz = viewModel.quiz {
                if !quiz.description.isEmpty {
                    Text(quiz.description)
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }
                
                // Assuming ProgressBar is a custom view you have defined elsewhere
                // If not, this line will cause a compile error.
                // For now, I'll comment it out or assume it exists.
                // ProgressBar(current: viewModel.currentQuestionIndex + 1, total: quiz.questions.count)
            }
            HStack(spacing: 12) {
                if viewModel.currentQuestionIndex > 0 {
                    Button {
                        viewModel.previousQuestion()
                    } label: {
                        Text("Previous")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(themeManager.colors.textPrimary.opacity(0.1))
                            .cornerRadius(18)
                    }
                }

                Button {
                    viewModel.nextQuestion()
                } label: {
                    HStack(spacing: 8) {
                        Text(viewModel.isLastQuestion ? "Finish Quiz" : "Next Question")
                        if !viewModel.isLastQuestion {
                            Image(systemName: "arrow.right")
                        }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(18)
                    .shadow(color: themeManager.colors.accentBlue.opacity(0.35), radius: 12)
                }
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [themeManager.colors.background, themeManager.colors.background.opacity(0)],
                startPoint: .bottom,
                endPoint: .top
            )
        )
    }
    
    // MARK: - RESULT VIEW
    private var quizResultView: some View {
        VStack(spacing: 32) {
            Spacer()
            
            ZStack {
                Circle()
                    .stroke(themeManager.colors.textPrimary.opacity(0.1), lineWidth: 20)
                    .frame(width: 200, height: 200)
                
                Circle()
                    .trim(from: 0, to: CGFloat(viewModel.score) / CGFloat(viewModel.totalPoints))
                    .stroke(themeManager.colors.accentBlue, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 4) {
                    Text("\(viewModel.score)")
                        .font(.system(size: 60, weight: .bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    Text("OUT OF \(viewModel.totalPoints)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
            
            VStack(spacing: 12) {
                Text(viewModel.score >= (viewModel.totalPoints / 2) ? "Great Job!" : "Keep Practicing")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("You have completed the quiz for \(courseTitle).")
                    .font(.system(size: 16))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                // SUBMISSION STATUS INDICATOR
                VStack(spacing: 8) {
                    switch viewModel.submissionStatus {
                    case .idle:
                        EmptyView()
                    case .submitting:
                        HStack {
                            ProgressView()
                            Text("Saving results...")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    case .success:
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(themeManager.colors.statusSuccess)
                            Text("Results Saved to Profile")
                                .foregroundColor(themeManager.colors.statusSuccess)
                                .fontWeight(.medium)
                        }
                    case .failure(let error):
                        VStack {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(themeManager.colors.statusDanger)
                                Text("Save Failed")
                                    .foregroundColor(themeManager.colors.statusDanger)
                                    .fontWeight(.bold)
                            }
                            Text(error)
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        .padding()
                        .background(themeManager.colors.statusDanger.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                .padding(.top, 10)
            }
            
            Spacer()
            
            // Navigation buttons
            VStack(spacing: 12) {
                // Next Lesson button (if not last lesson)
                if lessonIndex < totalLessons - 1 {
                    Button {
                        onCompletion?()
                        onNavigateToNext?()
                    } label: {
                        HStack {
                            Text("Next Lesson")
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(28)
                    }
                }
                
                // Back to Curriculum button
                Button {
                    onCompletion?()
                    dismiss()
                } label: {
                    Text("Back To Curriculum")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(lessonIndex < totalLessons - 1 ? themeManager.colors.textPrimary.opacity(0.1) : themeManager.colors.accentBlue)
                        .cornerRadius(28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(themeManager.colors.borderColor, lineWidth: lessonIndex < totalLessons - 1 ? 1 : 0)
                        )
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
    }
    
    // MARK: - ALREADY ATTEMPTED VIEW
    private var alreadyAttemptedView: some View {
        VStack(spacing: 32) {
            Spacer()
            
            ZStack {
                Circle()
                    .stroke(themeManager.colors.textPrimary.opacity(0.1), lineWidth: 20)
                    .frame(width: 200, height: 200)
                
                Circle()
                    .trim(from: 0, to: CGFloat(viewModel.previousResult?.score ?? 0) / 100.0)
                    .stroke(themeManager.colors.accentBlue, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 4) {
                    Text("\(viewModel.previousResult?.score ?? 0)%")
                        .font(.system(size: 50, weight: .bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    Text("YOUR SCORE")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
            
            VStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 40))
                    .foregroundColor(themeManager.colors.statusSuccess)
                
                Text("Quiz Already Completed")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("You have already attempted this quiz. Each quiz can only be taken once.")
                    .font(.system(size: 16))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                if let result = viewModel.previousResult {
                    VStack(spacing: 8) {
                        HStack(spacing: 20) {
                            VStack {
                                Text("\(result.correctAnswers)")
                                    .font(.title2.bold())
                                    .foregroundColor(themeManager.colors.statusSuccess)
                                Text("Correct")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            
                            VStack {
                                Text("\(result.totalQuestions - result.correctAnswers)")
                                    .font(.title2.bold())
                                    .foregroundColor(themeManager.colors.statusDanger)
                                Text("Wrong")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            
                            VStack {
                                Text("\(result.totalQuestions)")
                                    .font(.title2.bold())
                                    .foregroundColor(themeManager.colors.textPrimary)
                                Text("Total")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                        }
                        .padding()
                        .background(themeManager.colors.textPrimary.opacity(0.05))
                        .cornerRadius(16)
                    }
                    .padding(.top, 16)
                }
            }
            
            Spacer()
            
            // Navigation buttons
            VStack(spacing: 12) {
                // Next Lesson button (if not last lesson)
                if lessonIndex < totalLessons - 1 {
                    Button {
                        onCompletion?() // Update progress for already-completed quiz
                        onNavigateToNext?()
                    } label: {
                        HStack {
                            Text("Next Lesson")
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(28)
                    }
                }
                
                // Back to Curriculum button
                Button {
                    onCompletion?() // Update progress for already-completed quiz
                    dismiss()
                } label: {
                    Text("Back To Curriculum")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(lessonIndex < totalLessons - 1 ? themeManager.colors.textPrimary.opacity(0.1) : themeManager.colors.accentBlue)
                        .cornerRadius(28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 28)
                                .stroke(themeManager.colors.borderColor, lineWidth: lessonIndex < totalLessons - 1 ? 1 : 0)
                        )
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
    }
}

#Preview {
    QuizView(quizId: UUID(), courseTitle: "UX Design Essentials")
}
