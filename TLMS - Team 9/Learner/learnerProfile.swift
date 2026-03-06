
import SwiftUI
import Foundation

// MARK: - Profile View

struct ProfileView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = LearnerProfileViewModel()
    @State private var showingEditProfile = false
    @State private var showLogoutConfirmation = false

    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()

            // Show loading only on initial load (when no profile cached)
            if viewModel.isLoading && viewModel.profile == nil {
                ProgressView()
                    .tint(themeManager.colors.textPrimary)
                    .scaleEffect(1.5)
            } else if let profile = viewModel.profile {
                List {
                    // Profile Section
                    Section {
                        HStack(spacing: 16) {
                            // Avatar
                            AsyncImage(url: URL(string: profile.user.avatarUrl)) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                case .failure, .empty:
                                    Circle()
                                        .fill(LinearGradient(colors: [themeManager.colors.accentBlue, themeManager.colors.accentPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .overlay(Text(getInitials(from: profile.user.name)).foregroundColor(themeManager.colors.textPrimary).bold())
                                @unknown default:
                                    Circle().fill(themeManager.colors.textMuted.opacity(0.3))
                                }
                            }
                            .frame(width: 65, height: 65)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(profile.user.name)
                                    .font(.system(.headline, design: .rounded))
                                    .foregroundColor(themeManager.colors.textPrimary)
                                
                                Text("LEARNER")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(themeManager.colors.accentBlue.opacity(0.12))
                                    .foregroundColor(themeManager.colors.accentBlue)
                                    .cornerRadius(6)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    // Stats Grid Section
                    Section {
                        HStack(spacing: 12) {
                            LearnerStatCard(value: "\(profile.stats.coursesEnrolled)", label: "Enrolled", icon: "book.fill", color: themeManager.colors.accentBlue)
                            LearnerStatCard(value: "\(profile.stats.hoursSpent)", label: "Hours", icon: "clock.fill", color: themeManager.colors.statusWarning)
                            LearnerStatCard(value: "\(profile.stats.certificationsAchieved)", label: "Certs", icon: "checkmark.seal.fill", color: themeManager.colors.statusSuccess)
                        }
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    .listRowSeparator(.hidden)
                    
                    // Settings Section
                    Section(header: Text("Settings").foregroundColor(themeManager.colors.textSecondary)) {
                        NavigationLink(destination: ThemeSelectionView()) {
                            Label("Accessibility & Theme", systemImage: "paintbrush.fill")
                        }
                        
                        NavigationLink(destination: LearnerSecurityView()) {
                            Label("Security & Access", systemImage: "lock.fill")
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    .foregroundColor(.white)
                    
                    // Learner Tools Section
                    Section(header: Text("Learner Tools").foregroundColor(themeManager.colors.textSecondary)) {
                        NavigationLink(destination: LearnerPerformanceView(profile: profile)) {
                            Label("Performance & Progress", systemImage: "chart.line.uptrend.xyaxis")
                        }
                        .listRowSeparator(.hidden)
                        
                        NavigationLink(destination: QuizResultsDetailView(quizzes: profile.recentQuizzes)) {
                            Label("Recent Quiz Results", systemImage: "checkmark.seal.fill")
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    .foregroundColor(.white)
                    
                    // Logout Section
                    Section {
                        Button(action: {
                            showLogoutConfirmation = true
                        }) {
                            HStack {
                                Label("Log Out", systemImage: "power")
                                    .foregroundColor(themeManager.colors.statusDanger)
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    // Version Section
                    Section {
                        HStack {
                            Text("Version")
                                .foregroundColor(themeManager.colors.textPrimary)
                            Spacer()
                            Text("\(profile.appInfo.version) (\(profile.appInfo.build))")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                }
                .listStyle(InsetGroupedListStyle())
                .scrollContentBackground(.hidden)
                .navigationTitle("Profile")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Edit") {
                            showingEditProfile = true
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .font(.system(size: 16, weight: .semibold))
                    }
                }

            } else if let error = viewModel.errorMessage {

                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(themeManager.colors.statusDanger)

                    Text("Error Loading Profile")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(themeManager.colors.textPrimary)

                    Text(error)
                        .font(.system(size: 14))
                        .foregroundColor(themeManager.colors.textSecondary)
                        .multilineTextAlignment(.center)

                    Button("Retry") {
                        viewModel.fetchProfile()
                    }
                    .padding(.top)
                }
                .padding()
            }
        }
        .onAppear {
            print("🟢 ProfileView appeared → fetching learner profile")
            viewModel.fetchProfile()
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("CourseEnrolled"))) { _ in
            print("🔔 ProfileView received enrollment notification → refreshing stats")
            viewModel.fetchProfile()
        }
        .refreshable {
            print("🔄 ProfileView pull-to-refresh → refetching profile")
            viewModel.fetchProfile()
        }
        .alert("Log Out?", isPresented: $showLogoutConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) {
                viewModel.logOut()
            }
        } message: {
            Text("Are you sure you want to log out of your account?")
        }
        .fullScreenCover(isPresented: $showingEditProfile, onDismiss: {
            print("🔄 EditProfile dismissed → refreshing profile")
            viewModel.fetchProfile()
        }) {
            EditProfileView()
        }
    }
}

// MARK: - Progress

struct PerformanceProgressView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let progress: LearnerProgress

    var body: some View {
        VStack(spacing: 16) {

            Text("PERFORMANCE & PROGRESS")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(themeManager.colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 16) {

                HStack {
                    Text("Overall Completion")
                        .foregroundColor(themeManager.colors.textPrimary)
                    Spacer()
                    Text("\(progress.overallCompletion)%")
                        .foregroundColor(themeManager.colors.accentBlue)
                        .bold()
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(themeManager.colors.textPrimary.opacity(0.1))
                        Capsule()
                            .fill(themeManager.colors.accentBlue)
                            .frame(width: geo.size.width * CGFloat(progress.overallCompletion) / 100)
                    }
                }
                .frame(height: 8)

                Text("You're ahead on \(progress.aheadCourses) courses.")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            .padding(16)
            .background(themeManager.colors.cardBackground)
            .cornerRadius(16)
        }
    }
}

// MARK: - Quizzes

struct RecentQuizzesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let quizzes: [LearnerQuizResult]

    var body: some View {
        VStack(spacing: 16) {

            Text("RECENT QUIZ RESULTS")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(themeManager.colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(quizzes) { quiz in
                QuizCard(quiz: quiz)
            }
        }
    }
}

struct QuizCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let quiz: LearnerQuizResult

    var body: some View {
        VStack(spacing: 12) {

            HStack {
                Text(quiz.title)
                    .foregroundColor(themeManager.colors.textPrimary)
                Spacer()
                Text("\(quiz.score)%")
                    .foregroundColor(quiz.score >= 80 ? themeManager.colors.statusSuccess : themeManager.colors.statusWarning)
                    .bold()
            }

            ProgressView(value: Double(quiz.correct), total: Double(quiz.totalQuestions))
                .tint(themeManager.colors.accentBlue)
        }
        .padding(16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
    }
}

// MARK: - Quiz Results Detail View

struct QuizResultsDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let quizzes: [LearnerQuizResult]

    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()

            if quizzes.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 50))
                        .foregroundColor(themeManager.colors.textSecondary)
                    Text("No Quiz Results Found")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    Text("Complete a course quiz to see your results here.")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 18) {
                        ForEach(quizzes) { item in
                            NavigationLink {
                                QuizReviewAnswersView(quiz: item)
                            } label: {
                                DetailedQuizCard(quiz: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle("Quiz Results")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Detailed Quiz Card

struct DetailedQuizCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let quiz: LearnerQuizResult

    var body: some View {
        VStack(spacing: 14) {

            // Header
            HStack(alignment: .top) {

                HStack(spacing: 12) {
                    Circle()
                        .fill(quiz.score >= 80 ? themeManager.colors.statusSuccess.opacity(0.15) : themeManager.colors.statusWarning.opacity(0.15))
                        .frame(width: 42, height: 42)
                        .overlay(
                            Image(systemName: quiz.score >= 80 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(quiz.score >= 80 ? themeManager.colors.statusSuccess : themeManager.colors.statusWarning)
                                .font(.title2)
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(quiz.title)
                            .font(.headline)
                            .foregroundColor(themeManager.colors.textPrimary)

                        Text("\(quiz.date) • \(quiz.totalQuestions) Questions")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }

                Spacer()

                Text("\(quiz.score)%")
                    .font(.title2.bold())
                    .foregroundColor(quiz.score >= 80 ? themeManager.colors.statusSuccess : themeManager.colors.statusWarning)
            }

            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(themeManager.colors.statusDanger.opacity(0.25))

                    Capsule()
                        .fill(themeManager.colors.statusSuccess)
                        .frame(width: geo.size.width * CGFloat(quiz.score) / 100)
                }
            }
            .frame(height: 8)

            // Footer
            HStack {

                HStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CORRECT")
                            .font(.caption2)
                            .foregroundColor(themeManager.colors.textSecondary)
                        Text("\(quiz.correct)")
                            .font(.headline)
                            .foregroundColor(themeManager.colors.statusSuccess)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("INCORRECT")
                            .font(.caption2)
                            .foregroundColor(themeManager.colors.textSecondary)
                        Text("\(quiz.incorrect)")
                            .font(.headline)
                            .foregroundColor(themeManager.colors.statusDanger)
                    }
                }

                Spacer()

                HStack(spacing: 4) {
                    Text("Review Answers")
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.right")
                }
                .foregroundColor(themeManager.colors.accentBlue)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(themeManager.colors.cardBackground)
        )
    }
}


struct LearnerStatCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let value: String
    let label: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.12))
                .clipShape(Circle())
            
            VStack(spacing: 2) {
                Text(value)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text(label)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .textCase(.uppercase)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 0.5)
        )
    }
}


// MARK: - Helper Functions

func getInitials(from name: String) -> String {
    let components = name.split(separator: " ")
    if components.count >= 2 {
        let first = String(components[0].prefix(1))
        let last = String(components[1].prefix(1))
        return (first + last).uppercased()
    } else if let first = components.first {
        return String(first.prefix(2)).uppercased()
    }
    return "U"
}
