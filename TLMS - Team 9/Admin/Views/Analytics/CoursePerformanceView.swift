import SwiftUI
import Supabase
import Combine

// MARK: - Models

struct DetailedCoursePerformance: Identifiable {
    let id = UUID()
    let name: String
    let learners: String
    let learnerCount: Int
    let avgScore: Int
    let completionRate: Double
    let target: Double
    let color: Color
}

// MARK: - ViewModel

@MainActor
class CoursePerformanceViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var activeCourses: Int = 0
    @Published var totalLearners: Int = 0
    @Published var growthPercentage: String = "+0%"
    @Published var courses: [DetailedCoursePerformance] = []
    @Published var isLoading = false
    
    init() {
        // Data will be loaded when view appears with themeManager
    }
    
    func loadPerformanceData(themeManager: ThemeManager) async {
        print("📊 CoursePerformanceViewModel: Loading performance data")
        isLoading = true
        
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchSummaryStats() }
            group.addTask { await self.fetchCoursePerformances(themeManager: themeManager) }
        }
        
        isLoading = false
        print("✅ CoursePerformanceViewModel: Performance data loaded")
    }
    
    private func fetchSummaryStats() async {
        print("📈 CoursePerformanceViewModel: Fetching summary stats")
        
        do {
            // Active Courses
            let activeCount = try await client
                .from("new_courses")
                .select("*", head: true, count: .exact)
                .eq("status", value: "active")
                .execute()
                .count ?? 0
            
            // Total Enrollments (Current) used for "Total Learners" and Growth
            let currentEnrollmentsCount = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .execute()
                .count ?? 0
            
            // Calculate Growth (vs previous month)
            let calendar = Calendar.current
            let now = Date()
            let startOfCurrentMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
            
            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let startOfCurrentMonthStr = isoFormatter.string(from: startOfCurrentMonth)
            
            let enrollmentsBeforeThisMonth = try await client
                .from("course_enrollments")
                .select("*", head: true, count: .exact)
                .lt("created_at", value: startOfCurrentMonthStr)
                .execute()
                .count ?? 0
            
            let growth = enrollmentsBeforeThisMonth > 0
                ? (Double(currentEnrollmentsCount - enrollmentsBeforeThisMonth) / Double(enrollmentsBeforeThisMonth)) * 100
                : 0.0
            
            activeCourses = activeCount
            // We update totalLearners here to be accurate across the platform, 
            // overriding the sum-of-top-20 logic which might be incomplete.
            totalLearners = currentEnrollmentsCount 
            growthPercentage = growth >= 0 ? "+\(Int(growth))%" : "\(Int(growth))%"
            
            print("✅ CoursePerformanceViewModel: Stats - Active: \(activeCount), Learners: \(currentEnrollmentsCount), Growth: \(Int(growth))%")
            
        } catch {
            print("❌ CoursePerformanceViewModel: Failed to fetch summary stats")
            dump(error)
        }
    }
    
    private func fetchCoursePerformances(themeManager: ThemeManager) async {
        print("📚 CoursePerformanceViewModel: Fetching course performances")
        
        do {
            // Fetch all courses
            let allCourses: [CourseModel] = try await client
                .from("new_courses")
                .select()
                .limit(20)
                .execute()
                .value
            
            var performanceData: [DetailedCoursePerformance] = []
            
            for course in allCourses {
                // Get quiz scores
                struct AnalyticsQuizResult: Codable {
                    let id: UUID
                    let score: Int
                }
                
                let quizScores: [AnalyticsQuizResult] = try await client
                    .from("quiz_results")
                    .select() // Select all to be safe
                    .eq("course_id", value: course.id.uuidString)
                    .execute()
                    .value
                
                let totalScore = quizScores.map { $0.score }.reduce(0, +)
                let avgScore = quizScores.isEmpty ? 0 : Int(round(Double(totalScore) / Double(quizScores.count)))
                
                // Fetch all enrollments to calculate Average Progress
                // (Previously we only counted *completed* enrollments, but "Completion Rate" as a progress bar usually implies avg progress of the class)
                struct CourseEnrollmentProgress: Codable {
                    let progress: Double
                }
                
                let enrollmentRecords: [CourseEnrollmentProgress] = try await client
                    .from("course_enrollments")
                    .select("progress")
                    .eq("course_id", value: course.id.uuidString)
                    .execute()
                    .value
                
                let enrollmentCount = enrollmentRecords.count
                let totalProgress = enrollmentRecords.map { $0.progress }.reduce(0, +)
                // Accessing progress (0-100) and converting to 0-1 for the view
                let avgProgressPercent = enrollmentCount > 0 ? totalProgress / Double(enrollmentCount) : 0
                let completionRate = avgProgressPercent / 100.0
                
                let colors: [Color] = [
                    themeManager.colors.accentBlue,
                    themeManager.colors.accentPurple,
                    themeManager.colors.statusSuccess,
                    themeManager.colors.statusWarning,
                    themeManager.colors.statusDanger,
                    themeManager.colors.textSecondary
                ]
                
                let performance = DetailedCoursePerformance(
                    name: course.title,
                    learners: formatNumber(enrollmentCount),
                    learnerCount: enrollmentCount,
                    avgScore: avgScore,
                    completionRate: completionRate,
                    target: 0.85,
                    color: colors[performanceData.count % colors.count]
                )
                
                performanceData.append(performance)
            }
            
            // Sort by completion rate (highest first)
            courses = performanceData.sorted { $0.completionRate > $1.completionRate }
            
            // Calculate total learners from the displayed courses
            totalLearners = courses.map { $0.learnerCount }.reduce(0, +)
            
            print("✅ CoursePerformanceViewModel: Loaded \(courses.count) course performances. Total Learners: \(totalLearners)")
            
        } catch {
            print("❌ CoursePerformanceViewModel: Failed to fetch course performances")
            dump(error)
        }
    }
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1000 {
            let thousands = Double(number) / 1000.0
            return String(format: "%.1fk", thousands)
        }
        return "\(number)"
    }
}

struct CoursePerformanceView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = CoursePerformanceViewModel()
    
    var summaryStats: [(title: String, value: String, growth: Bool?)] {
        [
            (title: "Active Courses", value: "\(viewModel.activeCourses)", growth: nil),
            (title: "Total Learners", value: viewModel.totalLearners >= 1000 ? "\(String(format: "%.1f", Double(viewModel.totalLearners) / 1000.0))k" : "\(viewModel.totalLearners)", growth: nil),
            (title: "Growth", value: viewModel.growthPercentage, growth: true)
        ]
    }
    
    var body: some View {
        ZStack {
            // Background
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.horizontal)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                
                if viewModel.isLoading {
                    VStack(spacing: 20) {
                        Spacer()
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(themeManager.colors.accentBlue)
                        Text("Loading Course Performance...")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(themeManager.colors.textSecondary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 24) {
                            // Summary Stats
                            summaryStatsRow
                            
                            // Course List
                            courseListSection
                            
                            // Footer
                            Text("All data is up-to-date")
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                                .padding(.top, 20)
                                .padding(.bottom, 40)
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
        .onAppear {
            Task {
                await viewModel.loadPerformanceData(themeManager: themeManager)
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .tabBar)
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button(action: {
                presentationMode.wrappedValue.dismiss()
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.system(size: 20, weight: .semibold))
            }
            
            Spacer()
            
            Text("Course Performance")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
        }
    }
    
    // MARK: - Summary Stats Row
    private var summaryStatsRow: some View {
        HStack(spacing: 12) {
            ForEach(0..<summaryStats.count, id: \.self) { index in
                let stat = summaryStats[index]
                VStack(alignment: .leading, spacing: 8) {
                    Text(stat.title.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    Text(stat.value)
                        .font(.system(size: 20, design: .rounded).weight(.bold))
                        .foregroundColor(stat.growth == true ? themeManager.colors.statusSuccess : themeManager.colors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(themeManager.colors.cardBackground.opacity(0.6))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Course List Section
    private var courseListSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Top Performing Courses")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("Real-time data for current semester")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            VStack(spacing: 16) {
                ForEach(viewModel.courses) { course in
                    NavigationLink(destination: CourseAnalyticsView(courseName: course.name).environmentObject(themeManager)) {
                        DetailedCourseCard(course: course)
                            .environmentObject(themeManager)
                    }
                }
            }
        }
    }
}

// MARK: - Subviews & Models

struct DetailedCourseCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let course: DetailedCoursePerformance
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Text(course.name)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(2)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textMuted)
            }
            
            // Sub-info
            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Image(systemName: "person.3.fill")
                        .font(.caption)
                    Text("\(course.learners) Learners")
                        .font(.caption)
                }
                .foregroundColor(themeManager.colors.textSecondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "chart.bar.fill")
                        .font(.caption)
                    Text("\(course.avgScore)% Avg. Score")
                        .font(.caption)
                }
                .foregroundColor(themeManager.colors.textSecondary)
            }
            
            // Progress Section
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Completion Rate")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Spacer()
                    Text("\(Int(course.completionRate * 100))%")
                        .font(.caption.weight(.bold))
                        .foregroundColor(course.color)
                }
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(themeManager.colors.textPrimary.opacity(0.1))
                            .frame(height: 8)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(course.color)
                            .frame(width: geo.size.width * CGFloat(course.completionRate), height: 8)
                    }
                }
                .frame(height: 8)
                
                // Footer Labels
                HStack {
                    Text("CURRENT: \(Int(course.completionRate * 100))%")
                    Spacer()
                    Text("TARGET: \(Int(course.target * 100))%")
                }
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(themeManager.colors.textMuted)
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground.opacity(0.6))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}
