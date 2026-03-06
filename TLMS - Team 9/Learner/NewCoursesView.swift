

import SwiftUI

struct NewCoursesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = NewCoursesViewModel()
    @State private var selectedTab: String = "Top Picks"

    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView()
                        .tint(themeManager.colors.accentBlue)
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 16) {
                        Text("😕")
                            .font(.system(size: 40))
                        Text(error)
                            .foregroundColor(themeManager.colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Retry") {
                            Task { await viewModel.fetchData() }
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.top, 8)
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 28) {

                            // MARK: Header
                            headerSection

                            // MARK: Greeting
                            greetingSection

                            // MARK: Tabs
                            tabsSection

                            switch selectedTab {
                            case "Top Picks":
                                VStack(spacing: 28) {
                                    // MARK: Top Match Card
                                    if let topMatch = viewModel.topMatch {
                                        topMatchSection(course: topMatch)
                                    }

                                    // MARK: Skill Gaps
                                    if !viewModel.skillGaps.isEmpty {
                                        skillGapsSection
                                    }

                                    // MARK: Trending
                                    if !viewModel.trendingCourses.isEmpty {
                                        trendingSection
                                    }
                                }
                            case "Skill Gaps":
                                if !viewModel.skillGaps.isEmpty {
                                    skillGapsSection
                                } else {
                                    noDataPlaceholder(text: "No skill gaps identified yet.")
                                }
                            default:
                                EmptyView()
                            }
                        }
                        .padding(.bottom, 30)
                    }
                }
            }
        }
        .task {
            await viewModel.fetchData()
        }
    }

    // MARK: - Tab Specific Placeholders
    
    
    private func noDataPlaceholder(text: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundColor(themeManager.colors.textMuted.opacity(0.5))
            Text(text)
                .foregroundColor(themeManager.colors.textMuted)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Sections
    
    private var headerSection: some View {
        HStack {
            HStack(spacing: 12) {
                // Personalization: Using Avatar Image or Initials
                if !viewModel.avatarUrl.isEmpty {
                    AsyncImage(url: URL(string: viewModel.avatarUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure, .empty:
                            Circle().fill(themeManager.colors.accentBlue.opacity(0.8))
                        @unknown default:
                            Circle().fill(themeManager.colors.accentBlue.opacity(0.8))
                        }
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(themeManager.colors.accentBlue.opacity(0.8))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Text(String(viewModel.userName.prefix(1)).uppercased())
                                .foregroundColor(.white)
                                .font(.system(size: 16, weight: .bold))
                        )
                }

                HStack(spacing: 4) {
                    Text("New Courses")
                        .font(.title3.bold())
                        .foregroundColor(themeManager.colors.textPrimary)
                    Image(systemName: "sparkles")
                        .foregroundColor(themeManager.colors.accentBlue)
                        .font(.caption)
                }
            }

            Spacer()

            HStack(spacing: 18) {
                NavigationLink(destination: NewCoursesSearchView()) {
                    Image(systemName: "magnifyingglass")
                }
            }
            .foregroundColor(themeManager.colors.textPrimary)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }
    
    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hello \(viewModel.userName), here is your personalized path.")
                .font(.title.bold())
                .foregroundColor(themeManager.colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Group {
                Text("Explore courses tailored to ")
                    .foregroundColor(themeManager.colors.textSecondary)
                + Text("your skills")
                    .foregroundColor(themeManager.colors.accentBlue)
                + Text(" and learning goals.")
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }
    
    private var tabsSection: some View {
        Picker("Tabs", selection: $selectedTab) {
            Text("Top Picks").tag("Top Picks")
            Text("Skill Gaps").tag("Skill Gaps")
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    private func topMatchSection(course: CourseModel) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Top Match For You")
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)

                Spacer()

                Text("\(course.match_percentage)% Match")
                    .font(.caption.bold())
                    .foregroundColor(themeManager.colors.accentBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(themeManager.colors.accentBlue.opacity(0.2))
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 14) {
                // Image or Placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(
                            LinearGradient(
                                colors: [.cyan.opacity(0.3), .black.opacity(0.6)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    
                    if let thumb = course.thumbnail_url, !thumb.isEmpty {
                        AsyncImage(url: URL(string: thumb)) { img in
                            img.resizable().scaledToFill()
                        } placeholder: {
                            ProgressView().tint(themeManager.colors.textPrimary)
                        }
                    } else {
                        Image(systemName: "book.pages")
                            .font(.system(size: 60))
                            .foregroundColor(themeManager.colors.accentBlue.opacity(0.5))
                    }
                }
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 24))

                Text("\(course.level.uppercased()) • \(course.duration.uppercased())")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textMuted)

                Text(course.title)
                    .font(.title3.bold())
                    .foregroundColor(themeManager.colors.textPrimary)

                Text(course.instructorName)
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                // Rating and Reviews
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                            .font(.caption)
                        Text(String(format: "%.1f", course.rating))
                            .font(.subheadline.bold())
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                    
                    Text("•")
                        .foregroundColor(themeManager.colors.textMuted)
                    
                    Text("\(course.review_count ?? 0) reviews")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }

                NavigationLink(destination: CourseDetailView(course: course)) {
                    Text("Enroll Now")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(themeManager.colors.accentBlue)
                        .clipShape(Capsule())
                }
            }
            .padding()
            .background(themeManager.colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(themeManager.colors.borderColor, lineWidth: 1))
        }
        .padding(.horizontal)
    }

    private var skillGapsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Fill Your Skill Gaps")
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)

                Spacer()

                NavigationLink(destination: MaintenanceView()) {
                    Text("See All")
                        .foregroundColor(themeManager.colors.accentBlue)
                        .font(.subheadline)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(viewModel.skillGaps) { course in
                        NavigationLink(destination: CourseDetailView(course: course)) {
                            skillCard(course)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Trending Courses")
                .font(.headline)
                .foregroundColor(themeManager.colors.textPrimary)

            ForEach(viewModel.trendingCourses) { course in
                NavigationLink(destination: CourseDetailView(course: course)) {
                    trendingRow(course)
                }
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Components
    


    private func skillCard(_ course: CourseModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(themeManager.colors.accentBlue.opacity(0.2))
                
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundColor(themeManager.colors.accentBlue.opacity(0.4))
            }
            .frame(height: 130)

            Text(course.title)
                .foregroundColor(themeManager.colors.textPrimary)
                .font(.subheadline.bold())
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            // Rating display
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
                    .font(.caption2)
                Text(String(format: "%.1f", course.rating))
                    .font(.caption.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                Text("(\(course.review_count ?? 0))")
                    .font(.caption2)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            HStack {
                Text(course.level)
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textMuted)
                Spacer()
                Text("\(course.match_percentage)%")
                    .font(.caption.bold())
                    .foregroundColor(themeManager.colors.accentBlue)
            }
        }
        .padding()
        .frame(width: 240)
        .background(themeManager.colors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }

    private func trendingRow(_ course: CourseModel) -> some View {
        HStack {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(themeManager.colors.accentBlue.opacity(0.2))
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundColor(themeManager.colors.accentBlue.opacity(0.5))
            }
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(course.title)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                
                Text(course.duration)
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                Text("★ \(String(format: "%.1f", course.rating)) (\(course.review_count ?? 0))")
                    .font(.caption2)
                    .foregroundColor(.yellow)
            }

            Spacer()
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
}

#Preview {
    NewCoursesView()
}
