
import SwiftUI

struct MyCoursesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = MyCoursesViewModel()
    @State private var selectedTab: String = "In Progress"
    
    // Review State
    @State private var showReviewSheet = false
    @State private var selectedCourseForReview: MyCoursesViewModel.JoinedEnrollment?
    @State private var reviewRating: Int = 0
    @State private var reviewText: String = ""
    @State private var isSubmittingReview = false
    @State private var showReviewSuccess = false
    @State private var reviewError: String?
    
    var filteredCourses: [MyCoursesViewModel.JoinedEnrollment] {
        switch selectedTab {
        case "In Progress":
            return viewModel.enrollments.filter { $0.progress < 100 }
        case "Completed":
            return viewModel.enrollments.filter { $0.progress >= 100 }
        default:
            return viewModel.enrollments
        }
    }

    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    statsSection
                    filterTabs
                    courseList
                    Spacer(minLength: 100)
                }
                .padding()
            }
            .refreshable {
                await viewModel.fetchData()
            }
        }
        .task {
            await viewModel.fetchData()
        }
        .sheet(isPresented: $showReviewSheet) {
            reviewSheet
        }
    }
}

// MARK: - Header
private extension MyCoursesView {
    var header: some View {
        HStack {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    if !viewModel.avatarUrl.isEmpty {
                        AsyncImage(url: URL(string: viewModel.avatarUrl)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Image(systemName: "person.crop.circle.fill").foregroundColor(themeManager.colors.accentBlue)
                        }
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .frame(width: 44, height: 44)
                            .foregroundColor(themeManager.colors.accentBlue)
                    }

                    Circle()
                        .fill(Color.green)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.black, lineWidth: 2))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("My Courses")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)

                    Text("Welcome back, \(viewModel.userName)")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }

            Spacer()


        }
    }
}

// MARK: - Stats
private extension MyCoursesView {
    var statsSection: some View {
        HStack(spacing: 16) {
            MyCourseStatCard(title: "Active Courses", value: "\(viewModel.activeCount)", icon: "graduationcap.fill", color: themeManager.colors.accentBlue)
            MyCourseStatCard(title: "Avg. Completion", value: "\(viewModel.averageCompletion)%", icon: "chart.line.uptrend.xyaxis", color: themeManager.colors.statusSuccess)
        }
    }
}

// MARK: - Tabs
private extension MyCoursesView {
    var filterTabs: some View {
        Picker("Filter", selection: $selectedTab) {
            Text("In Progress").tag("In Progress")
            Text("Completed").tag("Completed")
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }
}

// MARK: - Course List
private extension MyCoursesView {
    var courseList: some View {
        VStack(spacing: 18) {
            if filteredCourses.isEmpty {
                emptyState(icon: "tray.fill", text: "No courses found", subtext: selectedTab == "Completed" ? "Finish a course to see it here!" : "Enroll in a course to start your journey.")
            } else {
                ForEach(filteredCourses) { enrollment in
                    courseRow(for: enrollment)
                }
            }
        }
    }

    private func courseRow(for enrollment: MyCoursesViewModel.JoinedEnrollment) -> some View {
        MyCourseCard(
            tag: enrollment.new_courses?.category ?? "General",
            tagColor: themeManager.colors.accentBlue,
            title: enrollment.new_courses?.title ?? "Course",
            author: enrollment.new_courses?.instructor_name_manual ?? "Instructor",
            progress: enrollment.progress / 100.0,
            time: enrollment.progress >= 100 ? "Completed" : (enrollment.remaining_time_label ?? "In Progress"),
            thumbnail_url: enrollment.new_courses?.thumbnail_url,
            courseId: enrollment.course_id,
            instructorName: enrollment.new_courses?.instructor_name_manual ?? "Instructor",
            enrollmentDate: enrollment.enrollment_date ?? Date(),
            onReviewTap: {
                selectedCourseForReview = enrollment
                reviewRating = 0
                reviewText = ""
                reviewError = nil
                showReviewSuccess = false
                showReviewSheet = true
            }
        )
    }

    private func emptyState(icon: String, text: String, subtext: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(themeManager.colors.textMuted.opacity(0.1))
            
            VStack(spacing: 8) {
                Text(text)
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text(subtext)
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 60)
        .padding(.horizontal, 40)
    }
}

// MARK: - Review Sheet
private extension MyCoursesView {
    var reviewSheet: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text("Rate and Review")
                            .font(.title3.bold())
                            .foregroundColor(themeManager.colors.textPrimary)
                        Text(selectedCourseForReview?.new_courses?.title ?? "Course")
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                    
                    // Stars
                    HStack(spacing: 12) {
                        ForEach(1...5, id: \.self) { star in
                            Button {
                                reviewRating = star
                            } label: {
                                Image(systemName: star <= reviewRating ? "star.fill" : "star")
                                    .font(.system(size: 32))
                                    .foregroundColor(star <= reviewRating ? .yellow : themeManager.colors.textMuted)
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    
                    // Review text
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Share your experience")
                            .font(.headline)
                            .foregroundColor(themeManager.colors.textPrimary)
                        
                        TextEditor(text: $reviewText)
                            .frame(height: 120)
                            .padding(12)
                            .scrollContentBackground(.hidden)
                            .background(themeManager.colors.cardBackground)
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor))
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                    
                    if let error = reviewError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(themeManager.colors.statusDanger)
                    }
                    
                    if showReviewSuccess {
                        Text("Review saved successfully!")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.statusSuccess)
                    }
                    
                    Spacer()
                    
                    Button {
                        submitReview()
                    } label: {
                        HStack {
                            if isSubmittingReview {
                                ProgressView().tint(.white)
                            } else {
                                Text("Submit Review")
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(reviewRating > 0 ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                        .foregroundColor(.white)
                        .cornerRadius(25)
                    }
                    .disabled(reviewRating == 0 || isSubmittingReview)
                }
                .padding(24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { showReviewSheet = false }
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
        }
    }
    
    func submitReview() {
        guard let enrollment = selectedCourseForReview else { return }
        isSubmittingReview = true
        reviewError = nil
        
        Task {
            do {
                try await viewModel.submitReview(
                    courseId: enrollment.course_id,
                    rating: reviewRating,
                    reviewText: reviewText
                )
                showReviewSuccess = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    showReviewSheet = false
                    isSubmittingReview = false
                }
            } catch {
                reviewError = "Failed to submit review: \(error.localizedDescription)"
                isSubmittingReview = false
            }
        }
    }
}


// MARK: - Components

struct MyCourseStatCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(value)
                    .font(.largeTitle.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                Spacer()
                Image(systemName: icon)
                    .foregroundColor(color)
            }
            Text(title)
                .font(.caption)
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(18)
    }
}



struct MyCourseCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let tag: String
    let tagColor: Color
    let title: String
    let author: String
    let progress: Double
    let time: String
    let thumbnail_url: String?
    var courseId: UUID = UUID()
    var instructorName: String = "Instructor"
    var enrollmentDate: Date = Date()
    var onReviewTap: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            
            NavigationLink(destination: CourseCurriculumView(
                courseId: courseId,
                courseTitle: title,
                currentProgress: Int(progress * 100),
                instructorName: instructorName
            )) {
                HStack(alignment: .top, spacing: 14) {
                    if let thumb = thumbnail_url, !thumb.isEmpty {
                        AsyncImage(url: URL(string: thumb)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            case .failure, .empty:
                                placeholderImage
                            @unknown default:
                                placeholderImage
                            }
                        }
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        placeholderImage
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(tag)
                                .font(.caption.bold())
                                .foregroundColor(themeManager.colors.accentBlue) // Using cyan-ish look
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(themeManager.colors.accentBlue.opacity(0.15))
                                .cornerRadius(6)

                            Spacer()
                            Text(time)
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                                .lineLimit(1)
                        }

                        Text(title)
                            .font(.headline)
                            .foregroundColor(themeManager.colors.textPrimary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        Text(author)
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
            }
            .buttonStyle(.plain)

            // Progress Bar
            VStack(spacing: 6) {
                HStack {
                    Text(progress == 0 ? "Not Started" : "Progress")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.caption.bold())
                        .foregroundColor(themeManager.colors.textPrimary)
                }

                ProgressView(value: progress)
                    .tint(themeManager.colors.accentBlue)
            }

            // Show different button based on completion status
            if progress >= 1.0 {
                VStack(spacing: 12) {
                    // View Certificate button - Cyan styled as in image
                    NavigationLink(destination: CertificateView(
                        courseTitle: title,
                        courseId: courseId,
                        instructorName: instructorName,
                        completionDate: Date()
                    )) {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("View Certificate")
                        }
                        .font(.subheadline.bold())
                        .foregroundColor(Color(hex: "030712")) // Dark text on cyan
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color(hex: "4dd0e1")) // Vibrant Cyan as in image
                        .cornerRadius(24)
                    }
                    
                    // Review button
                    Button {
                        onReviewTap?()
                    } label: {
                        HStack {
                            Image(systemName: "star.fill")
                            Text("Write a Review")
                        }
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(24)
                    }
                }
            } else if progress > 0 {
                NavigationLink(destination: CourseCurriculumView(
                    courseId: courseId,
                    courseTitle: title,
                    currentProgress: Int(progress * 100),
                    instructorName: instructorName
                )) {
                    Text("Resume Learning")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(24)
                }
            } else {
                NavigationLink(destination: CourseCurriculumView(
                    courseId: courseId,
                    courseTitle: title,
                    currentProgress: 0,
                    instructorName: instructorName
                )) {
                    Text("Start Course")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(24)
                }
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }

    private var placeholderImage: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(themeManager.colors.textMuted.opacity(0.15))
            .frame(width: 72, height: 72)
            .overlay(
                Image(systemName: "book.closed.fill")
                    .foregroundColor(themeManager.colors.textMuted.opacity(0.5))
            )
    }
}

#Preview {
    MyCoursesView()
}
