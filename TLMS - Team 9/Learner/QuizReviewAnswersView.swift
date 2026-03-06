
import SwiftUI

struct QuizReviewAnswersView: View {
    
    let quiz: LearnerQuizResult
    @StateObject private var viewModel = QuizReviewViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            AppColors.backgroundAlt
                .ignoresSafeArea()
            
            if viewModel.isLoading {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
            } else if let reviewData = viewModel.reviewData {
                ScrollView {
                    VStack(spacing: 24) {
                        headerSection(reviewData)
                        
                        ForEach(Array(reviewData.questions.enumerated()), id: \.element.id) { index, question in
                            questionSection(question, number: index + 1)
                            
                            if index < reviewData.questions.count - 1 {
                                divider
                            }
                        }
                        
                        doneButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 42))
                        .foregroundColor(.orange)
                    
                    Text("Error Loading Review")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
        .navigationTitle("Review Answers")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.fetchReviewData(for: quiz)
        }
    }
    
    // MARK: - Header Section
    private func headerSection(_ data: QuizReviewData) -> some View {
        VStack(spacing: 14) {
            
            RoundedRectangle(cornerRadius: 16)
                .fill((data.score >= 80 ? Color.green : Color.orange).opacity(0.25))
                .frame(width: 64, height: 64)
                .overlay(
                    Image(systemName: data.score >= 80 ? "checkmark.square.fill" : "exclamationmark.square.fill")
                        .foregroundColor(data.score >= 80 ? .green : .orange)
                        .font(.system(size: 28))
                )
            
            Text(data.quizTitle)
                .foregroundColor(.white)
                .font(.title3)
                .fontWeight(.bold)
            
            Text("Completed on \(data.completedDate)")
                .foregroundColor(AppColors.textSecondary)
                .font(.caption)
            
            HStack {
                stat("\(data.score)%", "SCORE", data.score >= 80 ? .green : .orange)
                verticalDivider
                stat("\(data.correctCount)/\(data.totalQuestions)", "CORRECT")
                verticalDivider
                stat(data.timeSpent, "TIME")
            }
            .padding()
            .background(AppColors.cardBackground)
            .cornerRadius(16)
        }
        .padding(.bottom, 6)
    }
    
    // MARK: - Question Section
    private func questionSection(_ question: QuizQuestion, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            
            headerRow("QUESTION \(number)", question.isCorrect ? "Correct" : "Incorrect", question.isCorrect ? .green : .red)
            
            Text(question.questionText)
                .foregroundColor(.white)
                .font(.headline)
            
            ForEach(question.answers) { answer in
                answerView(answer)
            }
        }
    }
    
    // MARK: - Answer View
    private func answerView(_ answer: QuizAnswer) -> some View {
        Group {
            if answer.wasSelected && answer.isCorrectAnswer {
                // User selected correct answer
                selectedCorrect(answer.answerText)
            } else if answer.wasSelected && !answer.isCorrectAnswer {
                // User selected wrong answer
                selectedWrong(answer.answerText)
            } else if !answer.wasSelected && answer.isCorrectAnswer {
                // Correct answer but not selected
                correctDashed(answer.answerText)
            } else {
                // Disabled wrong answer
                disabledAnswer(answer.answerText)
            }
        }
    }
    
    // MARK: - Answer Components
    private func headerRow(_ title: String, _ status: String, _ color: Color) -> some View {
        HStack {
            Text(title)
                .foregroundColor(AppColors.textSecondary)
                .font(.caption)
            
            Spacer()
            
            HStack(spacing: 4) {
                Image(systemName: status == "Correct"
                      ? "checkmark.circle.fill"
                      : "xmark.circle.fill")
                Text(status)
            }
            .font(.caption)
            .foregroundColor(color)
        }
    }
    
    private func disabledAnswer(_ text: String) -> some View {
        HStack {
            Circle()
                .stroke(Color.gray)
                .frame(width: 22, height: 22)
            
            Text(text)
                .foregroundColor(.gray)
            
            Spacer()
        }
        .padding()
        .background(AppColors.cardBackground)
        .cornerRadius(14)
        .opacity(0.6)
    }
    
    private func selectedCorrect(_ text: String) -> some View {
        answerRow(text, "YOU", .green, "checkmark")
    }
    
    private func selectedWrong(_ text: String) -> some View {
        answerRow(text, "YOU", .red, "xmark")
    }
    
    private func correctDashed(_ text: String) -> some View {
        answerRow(text, "CORRECT", .green, "checkmark", dashed: true)
    }
    
    private func answerRow(
        _ text: String,
        _ tag: String,
        _ color: Color,
        _ icon: String,
        dashed: Bool = false
    ) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 22, height: 22)
                .overlay(
                    Image(systemName: icon)
                        .foregroundColor(.white)
                        .font(.caption)
                )
            
            Text(text)
                .foregroundColor(.white)
                .fontWeight(.semibold)
            
            Spacer()
            
            Text(tag)
                .font(.caption2)
                .fontWeight(.bold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color.opacity(0.2))
                .foregroundColor(color)
                .cornerRadius(6)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .stroke(color,
                        style: StrokeStyle(
                            lineWidth: 2,
                            dash: dashed ? [6] : []
                        ))
        )
        .background(color.opacity(0.1))
        .cornerRadius(14)
    }
    
    // MARK: - Helper Views
    private var divider: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.3))
            .frame(height: 1)
            .padding(.vertical, 6)
    }
    
    private func stat(_ value: String, _ label: String, _ color: Color = .white) -> some View {
        VStack {
            Text(value)
                .foregroundColor(color)
                .font(.title3)
                .fontWeight(.bold)
            Text(label)
                .foregroundColor(AppColors.textSecondary)
                .font(.caption2)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var verticalDivider: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.3))
            .frame(width: 1, height: 28)
    }
    
    private var doneButton: some View {
        Button("Done") {
            dismiss()
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(AppColors.accentBlue)
        .foregroundColor(.white)
        .cornerRadius(14)
        .padding(.top, 10)
    }
}
