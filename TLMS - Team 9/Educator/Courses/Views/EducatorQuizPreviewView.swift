
import SwiftUI

@MainActor
struct EducatorQuizPreviewView: View {
    let quizId: UUID
    let title: String
    @Environment(\.presentationMode) var presentationMode
    @State private var quiz: QuizModel?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showResults = false

    var body: some View {
        ZStack {
            Color(hex: "111827").ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if isLoading {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Loading quiz...")
                        .foregroundColor(.gray)
                        .padding()
                    Spacer()
                } else if let error = errorMessage {
                    Spacer()
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                        .foregroundColor(.orange)
                    Text(error)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                    Button("Retry") { Task { await load() } }
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(8)
                    Spacer()
                } else if let quiz = quiz {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(quiz.title)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.white)

                            ForEach(quiz.questions.indices, id: \.self) { idx in
                                let q = quiz.questions[idx]
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Q\(idx + 1). \(q.text)")
                                        .foregroundColor(.white)
                                        .fontWeight(.semibold)

                                    VStack(alignment: .leading, spacing: 8) {
                                        ForEach(q.options.indices, id: \.self) { oidx in
                                            let opt = q.options[oidx]
                                            HStack {
                                                Image(systemName: opt.isCorrect ? "checkmark.circle.fill" : "circle")
                                                    .foregroundColor(opt.isCorrect ? .green : .gray)
                                                Text(opt.text)
                                                    .foregroundColor(.white)
                                                Spacer()
                                            }
                                            .padding(10)
                                            .background(Color(hex: "1F2937"))
                                            .cornerRadius(8)
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                } else {
                    Spacer()
                    Text("No quiz data available")
                        .foregroundColor(.gray)
                    Spacer()
                }
            }

            // Present results view as a full screen cover when requested
            .fullScreenCover(isPresented: $showResults) {
                if let quiz = quiz {
                    QuizResultsView(quizId: quiz.id, quizTitle: quiz.title, courseName: "")
                } else {
                    ProgressView()
                }
            }
        }
        .navigationBarHidden(true)
        .task { await load() }
    }

    private var header: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.white)
                    .font(.system(size: 18, weight: .bold))
            }

            Spacer()

            Text("Quiz Preview")
                .foregroundColor(.white)
                .fontWeight(.bold)

            Spacer()

            Button(action: { showResults = true }) {
                Text("Results")
                    .foregroundColor(.blue)
                    .fontWeight(.bold)
            }
        }
        .padding()
        .background(Color(hex: "111827"))
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let fetched = try await QuizService.shared.fetchQuiz(id: quizId)
            self.quiz = fetched
        } catch {
            errorMessage = "Failed to load quiz: \(error.localizedDescription)"
        }
        isLoading = false
    }
}

struct EducatorQuizPreviewView_Previews: PreviewProvider {
    static var previews: some View {
        EducatorQuizPreviewView(quizId: UUID(), title: "Sample Quiz")
    }
}
