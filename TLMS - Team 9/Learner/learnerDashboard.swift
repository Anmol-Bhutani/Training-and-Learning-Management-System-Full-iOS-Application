

import SwiftUI

public struct LearnerDashboard: View {

    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedDate: Date = Date()
    @StateObject private var viewModel = LearnerDashboardViewModel()
    @StateObject private var recommendationVM = RecommendationViewModel()

    public init() {}

    public var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.dashboardBackground.ignoresSafeArea()
                
                if viewModel.isLoading && viewModel.userName == "User" {
                    ProgressView()
                        .tint(themeManager.colors.accentBlue)
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            headerSection
                            
                            if let firstEnrollment = viewModel.recentEnrollments.first {
                                resumeLearningCard(enrollment: firstEnrollment)
                            }
                            
                            statsSection
                            scheduleSection
                            upcomingSection
                            
                            if !viewModel.recentEnrollments.isEmpty {
                                recentCoursesSection
                            }
                            
                            pickedForYouSection
                        }
                        .padding()
                    }
                }
            }
            .navigationBarHidden(true)
            .task {
                await viewModel.fetchData()
            }
        }
    }
}

// MARK: - Header
private extension LearnerDashboard {

    var headerSection: some View {
        HStack {
            HStack(spacing: 12) {
                // Avatar or Icon
                if !viewModel.avatarUrl.isEmpty {
                    AsyncImage(url: URL(string: viewModel.avatarUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: .fill)
                        default:
                            Image(systemName: "person.fill").foregroundColor(themeManager.colors.accentBlue)
                        }
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(themeManager.colors.accentBlue.opacity(0.2), lineWidth: 1))
                } else {
                    Circle()
                        .fill(themeManager.colors.accentBlue.opacity(0.2))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Image(systemName: "person.fill")
                                .foregroundColor(themeManager.colors.accentBlue)
                                .font(.system(size: 20, weight: .semibold))
                        )
                }

                VStack(alignment: .leading) {
                    Text("\(viewModel.greeting),")
                        .foregroundColor(themeManager.colors.textMuted)
                        .font(.subheadline)
                    Text(viewModel.userName)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .font(.title2.bold())
                }
            }

            Spacer()

        }
    }
}

// MARK: - Resume Learning
private extension LearnerDashboard {

    func resumeLearningCard(enrollment: CourseEnrollment) -> some View {
        ZStack(alignment: .bottomLeading) {

            Rectangle()
                .fill(themeManager.colors.dashboardCard)
                .frame(height: 260)
                .cornerRadius(20)

            VStack(alignment: .leading, spacing: 16) {

                Text("Resume Learning")
                    .font(.caption.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(8)

                Spacer()

                Text(enrollment.course_title ?? "Continuing Course")
                    .font(.title3.bold())
                    .foregroundColor(themeManager.colors.textPrimary)

                Text(enrollment.current_module ?? "Current Module")
                    .foregroundColor(themeManager.colors.textSecondary)

                HStack {
                    Text("\(Int(enrollment.progress))% Complete")
                    Spacer()
                    Text(enrollment.remaining_time_label ?? "")
                }
                .font(.caption)
                .foregroundColor(themeManager.colors.textMuted)

                ProgressView(value: enrollment.progress / 100.0)
                    .tint(themeManager.colors.accentBlue)

                NavigationLink(destination: CourseCurriculumView(
                    courseId: enrollment.course_id,
                    courseTitle: enrollment.course_title ?? "Course",
                    currentProgress: Int(enrollment.progress),
                    instructorName: enrollment.instructor_name ?? "Instructor"
                )) {
                    Text("Resume Lesson")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(10)
                }
            }
            .padding()
        }
    }
}

// MARK: - Stats
private extension LearnerDashboard {

    var statsSection: some View {
        HStack(spacing: 16) {
            statCard("flame.fill", "STREAK", "\(viewModel.stats.streak_days ?? 0) Days", themeManager.colors.statusDanger)
            statCard("star.fill", "EARNED", "\(viewModel.stats.certifications_achieved) Certs", themeManager.colors.accentPurple)
            statCard("clock.fill", "TIME", "\(viewModel.stats.hours_spent)h", themeManager.colors.statusSuccess)
        }
    }

    func statCard(_ icon: String, _ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(title).font(.caption).foregroundColor(themeManager.colors.textMuted)
            Text(value).font(.headline).foregroundColor(themeManager.colors.textPrimary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(themeManager.colors.dashboardCard))
    }
}

// MARK: - Schedule
private extension LearnerDashboard {

    var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                Text("Schedule")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.title3.bold())
                Spacer()
                Text(Date().formatted(.dateTime.month().year()))
                    .foregroundColor(themeManager.colors.accentBlue)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(next7Days(), id: \.self) { date in
                        calendarDay(date: date)
                    }
                }
            }

            VStack(spacing: 12) {
                if eventsForSelectedDate.isEmpty {
                    Text("No events for today")
                        .foregroundColor(themeManager.colors.textMuted)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 12).fill(themeManager.colors.dashboardCard))
                } else {
                    ForEach(eventsForSelectedDate) { event in
                        eventRow(event)
                    }
                }
            }
        }
    }
}

// MARK: - Upcoming
private extension LearnerDashboard {

    var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Upcoming Next")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.title3.bold())
                Spacer()
                if viewModel.allEvents.count > 1 {
                    Text("\(viewModel.allEvents.count) items")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textMuted)
                }
            }
            
            if let nextEvent = viewModel.allEvents.first(where: { $0.event_date >= Date() }) {
                upcomingItem(event: nextEvent)
            } else {
                Text("All caught up!")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textMuted)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.dashboardCard))
            }
        }
    }

    func upcomingItem(event: CalendarEvent) -> some View {
        NavigationLink(destination: eventDestination(event)) {
            HStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(event.event_date.formatted(.dateTime.day()))
                        .font(.headline)
                    Text(event.event_date.formatted(.dateTime.month(.abbreviated)))
                        .font(.caption.bold())
                }
                .foregroundColor(.white)
                .frame(width: 50, height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(event.type == .test ? themeManager.colors.statusDanger : themeManager.colors.accentBlue)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(event.event_type.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(event.type == .test ? themeManager.colors.statusDanger : themeManager.colors.accentBlue)
                    
                    Text(event.title)
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(event.time_label ?? "Today")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(themeManager.colors.textMuted)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(themeManager.colors.dashboardCard))
        }
    }
}

// MARK: - Recent Courses
private extension LearnerDashboard {

    var recentCoursesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Courses")
                .foregroundColor(themeManager.colors.textPrimary)
                .font(.title3.bold())

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.recentEnrollments.dropFirst()) { enrollment in
                        NavigationLink(destination: CourseCurriculumView(
                            courseId: enrollment.course_id,
                            courseTitle: enrollment.course_title ?? "Course",
                            currentProgress: Int(enrollment.progress),
                            instructorName: enrollment.instructor_name ?? "Instructor"
                        )) {
                            courseCard(enrollment.course_title ?? "Course", "\(Int(enrollment.progress))%")
                        }
                    }
                }
            }
        }
    }

    func courseCard(_ title: String, _ progress: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Rectangle().fill(themeManager.colors.inputBackground).frame(height: 120)
                Image(systemName: "book.fill").foregroundColor(themeManager.colors.accentBlue.opacity(0.5))
            }
            Text(title).bold().foregroundColor(themeManager.colors.textPrimary).lineLimit(1)
            Text("\(progress) complete").font(.caption).foregroundColor(themeManager.colors.textMuted)
        }
        .frame(width: 220)
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(themeManager.colors.dashboardCard))
    }
}

// MARK: - Picked For You (ML Section)
private extension LearnerDashboard {

    var pickedForYouSection: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                Image(systemName: "sparkles").foregroundColor(themeManager.colors.accentBlue)
                Text("Picked for You")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.title3.bold())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(recommendationVM.recommendedCourses) { course in
                        NavigationLink(destination: CourseDetailView(course: CourseModel(
                            id: course.id,
                            title: course.title,
                            description: nil,
                            instructor_id: nil,
                            instructor_name_manual: course.author,
                            level: "Intermediate",
                            duration: "6 weeks",
                            category: course.category,
                            thumbnail_url: nil,
                            rating: 0.0,
                            match_percentage: course.match,
                            status: "active",
                            is_top_match: false,
                            created_at: nil
                        ))) {
                            VStack(alignment: .leading, spacing: 8) {

                                ZStack(alignment: .topTrailing) {
                                    Rectangle()
                                        .fill(themeManager.colors.inputBackground)
                                        .frame(height: 120)

                                    Text("\(course.match)% Match")
                                        .font(.caption.bold())
                                        .padding(6)
                                        .background(themeManager.colors.statusSuccess)
                                        .cornerRadius(10)
                                        .padding(8)
                                }

                                Text(course.category)
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.accentBlue)

                                Text(course.title)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                    .bold()
                                    .lineLimit(1)

                                Text("By \(course.author)")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textMuted)
                            }
                            .frame(width: 220)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 12).fill(themeManager.colors.dashboardCard))
                        }
                    }
                }
            }
        }
        .onAppear {
            recommendationVM.fetchRecommendations()
        }
    }
}

// MARK: - Helpers
private extension LearnerDashboard {

    var eventsForSelectedDate: [CalendarEvent] {
        viewModel.allEvents.filter { Calendar.current.isDate($0.event_date, inSameDayAs: selectedDate) }
    }
    
    // Check if date has quiz events
    func hasImportantEvent(on date: Date) -> Bool {
        viewModel.allEvents.contains { event in
            Calendar.current.isDate(event.event_date, inSameDayAs: date) &&
            event.event_type == "test"
        }
    }

    func calendarDay(date: Date) -> some View {
        let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)
        let hasEvent = hasImportantEvent(on: date)
        
        return ZStack(alignment: .topTrailing) {
            VStack {
                Text(date.formatted(.dateTime.weekday(.abbreviated)))
                Text(date.formatted(.dateTime.day()))
            }
            .foregroundColor(isSelected ? .white : themeManager.colors.textMuted)
            .frame(width: 56, height: 64)
            .background(isSelected ? themeManager.colors.accentBlue : themeManager.colors.dashboardCard)
            .cornerRadius(12)
            
            // Red dot indicator in top-right corner for quiz/assignment
            if hasEvent {
                Circle()
                    .fill(themeManager.colors.statusDanger)
                    .frame(width: 8, height: 8)
                    .offset(x: -8, y: 8)
            }
        }
        .onTapGesture { selectedDate = date }
    }

    func eventRow(_ event: CalendarEvent) -> some View {
        NavigationLink(destination: eventDestination(event)) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.title).bold()
                    if let time = event.time_label {
                        Text(time).font(.caption).foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(themeManager.colors.textMuted)
            }
            .foregroundColor(themeManager.colors.textPrimary)
            .padding()
            .background(RoundedRectangle(cornerRadius: 12).fill(themeManager.colors.dashboardCard))
        }
    }
    
    @ViewBuilder
    func eventDestination(_ event: CalendarEvent) -> some View {
        if let courseId = event.course_id {
            CourseCurriculumView(
                courseId: courseId,
                courseTitle: event.title.replacingOccurrences(of: "Continue: ", with: "").replacingOccurrences(of: " - Quiz", with: ""),
                currentProgress: 0,
                instructorName: "Instructor"
            )
        } else {
            MaintenanceView()
        }
    }

    func next7Days() -> [Date] {
        let today = Calendar.current.startOfDay(for: Date())
        return (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
    }
}

// MARK: - Theme
// Replaced cardBackground with direct RoundedRectangle usage for better clarity and reactivity


#Preview {
    LearnerDashboard()
}

