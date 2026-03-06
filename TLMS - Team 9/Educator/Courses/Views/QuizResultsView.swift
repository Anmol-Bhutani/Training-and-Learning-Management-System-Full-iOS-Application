import SwiftUI

struct QuizResultsView: View {
    @StateObject private var viewModel: QuizResultsViewModel
    @Environment(\.presentationMode) var presentationMode
    
    init(quizId: UUID, quizTitle: String = "", courseName: String = "") {
        _viewModel = StateObject(wrappedValue: QuizResultsViewModel(quizId: quizId, quizTitle: quizTitle, courseName: courseName))
    }
    
    var body: some View {
        ZStack {
            Color(hex: "111827")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                headerView
                
                if viewModel.isLoading {
                    Spacer()
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Loading results...")
                        .foregroundColor(.gray)
                        .padding()
                    Spacer()
                } else if let error = viewModel.errorMessage {
                    Spacer()
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundColor(.orange)
                    Text(error)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                    Button("Retry") {
                        Task { await viewModel.loadData() }
                    }
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
                    Spacer()
                } else if viewModel.studentResults.isEmpty {
                    Spacer()
                    Image(systemName: "tray.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.gray.opacity(0.5))
                    Text("No results yet for this quiz.")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text("When students take the quiz, their scores will appear here.")
                        .font(.subheadline)
                        .foregroundColor(.gray.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding()
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            summaryMetricsView
                            studentListView
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 100)
                    }
                }
            }
            
            // Publish button removed per request
        }
        .navigationBarHidden(true)
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button(action: {
                presentationMode.wrappedValue.dismiss()
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(.white)
                    .font(.system(size: 20, weight: .semibold))
            }
            
            Spacer()
            
            Text("Grading Results")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            
            Spacer()
            
            // Share button removed
        }
        .padding()
        .background(Color(hex: "111827"))
    }
    
    // MARK: - Summary Metrics
    private var summaryMetricsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title Card
            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.courseName.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white.opacity(0.6))
                
                Text(viewModel.quizTitle)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                LinearGradient(gradient: Gradient(colors: [Color.blue.opacity(0.8), Color.blue.opacity(0.4)]), startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .cornerRadius(16)
            
            // Metrics Cards
            HStack(spacing: 12) {
                QuizMetricCard(title: "AVERAGE", value: "\(viewModel.averageScore)%", subValue: "↑ \(viewModel.averageScoreChange)%", subValueColor: .green)
                QuizMetricCard(title: "GRADED", value: "\(viewModel.gradedCount)", subValue: "/\(viewModel.totalEnrolled)", subValueColor: .gray)
                QuizMetricCard(title: "PENDING", value: "\(viewModel.pendingCount)", subValue: nil, subValueColor: .clear)
            }
        }
    }
    
    
    // MARK: - Student List
    private var studentListView: some View {
        VStack(spacing: 16) {
            // Filters
            // Filters removed per request (All Students button hidden)
            
            HStack {
                Text("STUDENT RESULTS")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.gray)
                Spacer()
            }
            .padding(.top, 8)
            
            LazyVStack(spacing: 12) {
                ForEach(Array(viewModel.filteredResults.enumerated()), id: \.element.id) { index, item in
                    let displayName = item.name ?? "Student \(index + 1)"
                    QuizStudentRow(
                        name: displayName,
                        avatarUrl: item.avatarUrl,
                        score: item.score ?? 0,
                        status: item.attempted ? .graded : .pending
                    )
                }
            }
        }
    }
    
    // Score distribution, All Students button, and Publish Grades removed per request
}

// MARK: - Subcomponents

struct QuizMetricCard: View {
    let title: String
    let value: String
    let subValue: String?
    let subValueColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
            
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                if let sub = subValue {
                    Text(sub)
                        .font(.caption)
                        .foregroundColor(subValueColor)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 80) // Fixed height for uniformity
        .padding()
        .background(Color(hex: "1F2937"))
        .cornerRadius(12)
    }
}

struct FilterButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    var isWarning: Bool = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .font(.subheadline)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(isSelected ? (isWarning ? Color.orange.opacity(0.2) : Color.blue) : Color.clear)
            .foregroundColor(isSelected ? (isWarning ? Color.orange : Color.white) : Color.gray)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? Color.clear : Color.gray.opacity(0.5), lineWidth: 1)
            )
        }
    }
}

enum StudentStatus {
    case graded
    case pending
}

struct QuizStudentRow: View {
    let name: String
    let avatarUrl: String?
    let score: Int
    let status: StudentStatus
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            if let urlString = avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(Color.gray.opacity(0.3))
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(.white.opacity(0.5))
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                
                // Progress Bar
                if status == .graded {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.3))
                                .frame(height: 6)
                            
                            Capsule()
                                .fill(score >= 90 ? Color.green : (score >= 60 ? Color.blue : Color.orange))
                                .frame(width: geo.size.width * (CGFloat(score) / 100), height: 6)
                        }
                    }
                    .frame(height: 6)
                } else {
                    Text("Pending")
                        .font(.caption)
                        .italic()
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            if status == .graded {
                HStack(spacing: 4) {
                    if score < 60 {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                    Text("\(score)%")
                        .fontWeight(.bold)
                        .foregroundColor(score < 60 ? .orange : .white)
                }
            } else {
                Image(systemName: "ellipsis")
                    .foregroundColor(.gray)
            }
            
            // Chevron removed
        }
        .padding()
        .background(Color(hex: "1F2937"))
        .cornerRadius(12)
    }
}
