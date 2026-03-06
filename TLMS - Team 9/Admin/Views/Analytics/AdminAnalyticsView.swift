import SwiftUI

struct AdminAnalyticsView: View {
    @StateObject private var viewModel = AdminAnalyticsViewModel()
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.presentationMode) var presentationMode
    @State private var showExportToast = false
    @State private var showFilterSheet = false
    @State private var showExportSheet = false
    
    var body: some View {
        ZStack {
            // Background
            themeManager.colors.background
                .ignoresSafeArea()
            
            if viewModel.isLoading {
                // Loading State
                VStack(spacing: 24) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(themeManager.colors.accentBlue)
                    
                    Text("Loading Analytics...")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            } else {
                VStack(spacing: 0) {
                    // Custom Header
                    headerView
                        .padding(.horizontal)
                        .padding(.top, 10)
                        .padding(.bottom, 20)
                    
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 24) {
                            // Stats Grid
                            statsGrid
                            
                            // Active Filter Display
                            if let educator = viewModel.activeFilterEducator {
                                activeFilterBadge(educator: educator)
                            }
                            
                            // Regional Distribution Chart
                            regionalDistributionChartSection
                            
                            // Course Performance
                            coursePerformanceSection
                            
                            // Enrollment Trends
                            enrollmentTrendsSection
                            
                            // Bottom Padding for sticky bar
                            Color.clear.frame(height: 100)
                        }
                        .padding(.horizontal)
                    }
                }
                
                // Sticky Bottom Actions
                VStack {
                    Spacer()
                    bottomActionBar
                }
                .ignoresSafeArea(.keyboard)
                
                // Toast
                if showExportToast {
                    VStack {
                        Spacer()
                        Text("Report Exported Successfully!")
                            .font(.caption)
                            .padding()
                            .background(.ultraThinMaterial)
                            .cornerRadius(10)
                            .padding(.bottom, 100)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    .zIndex(100)
                }
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await viewModel.loadAnalyticsData()
        }

        .sheet(isPresented: $showFilterSheet) {
            AnalyticsFilterSheet(onApply: { educator in
                Task {
                    await viewModel.applyFilters(educator: educator)
                }
            })
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showExportSheet) {
            ExportReportSheet(
                stats: viewModel.stats,
                performance: viewModel.coursePerformance,
                trends: viewModel.enrollmentTrends,
                regions: viewModel.regionalDistribution,
                onConfirm: { _ in }, // Not used with ShareLink
                onCancel: {}
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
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
            
            Text("Analytics")
                .font(.system(.title2, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
                .padding(.leading, 8)
            
            Spacer()
        }
    }
    
    // MARK: - Stats Grid
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(viewModel.stats) { stat in
                AnalyticsStatCard(stat: stat)
                    .environmentObject(themeManager)
            }
        }
    }
    
    // MARK: - Active Filter Badge
    private func activeFilterBadge(educator: String) -> some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .foregroundColor(themeManager.colors.accentBlue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Filtered by Educator")
                        .font(.caption2)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Text(educator)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                
                Spacer()
                
                Button(action: {
                    Task {
                        await viewModel.clearFilters()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark.circle.fill")
                        Text("Clear")
                            .font(.caption.weight(.medium))
                    }
                    .foregroundColor(themeManager.colors.textSecondary)
                }
            }
            .padding()
            .background(themeManager.colors.accentBlue.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(themeManager.colors.accentBlue.opacity(0.3), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Regional Distribution Chart
    private var regionalDistributionChartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Regional Distribution")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Spacer()
                
                NavigationLink(destination: RegionalAnalyticsView().environmentObject(themeManager)) {
                    Text("View Map")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
            
            if viewModel.regionalDistribution.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "map")
                        .font(.system(size: 30))
                        .foregroundColor(themeManager.colors.textMuted)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("No location data available")
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                        Text("Users can share location in Security & Access")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(themeManager.colors.cardBackground.opacity(0.6))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            } else {
                VStack(spacing: 16) {
                    // Bar Chart
                    HStack(alignment: .bottom, spacing: 12) {
                        ForEach(viewModel.regionalDistribution) { data in
                            VStack(spacing: 8) {
                                // Count label
                                Text("\(data.count)")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundColor(themeManager.colors.accentBlue)
                                
                                // Bar
                                let maxCount = viewModel.regionalDistribution.map { $0.count }.max() ?? 1
                                let barHeight = CGFloat(data.count) / CGFloat(maxCount) * 120
                                
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(
                                        LinearGradient(
                                            colors: [themeManager.colors.accentBlue, themeManager.colors.accentBlue.opacity(0.6)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(height: max(barHeight, 20))
                                
                                // Region label
                                Text(data.region)
                                    .font(.system(.caption2, design: .rounded).weight(.medium))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                    .lineLimit(1)
                                    .frame(maxWidth: 60)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 180)
                    .padding()
                    .background(themeManager.colors.cardBackground.opacity(0.3))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(themeManager.colors.borderColor, lineWidth: 1)
                    )
                }
            }
        }
    }
    
    // MARK: - Course Performance
    private var coursePerformanceSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Course Performance")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Spacer()
                
                NavigationLink(destination: CoursePerformanceView().environmentObject(themeManager)) {
                    Text("View All")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
            
            // Show only first course (highest completion rate)
            if let firstCourse = viewModel.coursePerformance.first {
                NavigationLink(destination: CourseAnalyticsView(courseName: firstCourse.name).environmentObject(themeManager)) {
                    CoursePerformanceRow(course: firstCourse)
                        .environmentObject(themeManager)
                }
            } else {
                Text("No course data available")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            }
        }
    }
    
    // MARK: - Enrollment Trends
    private var enrollmentTrendsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Enrollment Trends")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            VStack(spacing: 20) {
                // Chart Container
                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(viewModel.enrollmentTrends) { data in
                        VStack(spacing: 8) {
                            // Count Label above bar
                            Text("\(Int(data.value))")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundColor(data.value == viewModel.enrollmentTrends.map { $0.value }.max() ? themeManager.colors.accentBlue : themeManager.colors.textSecondary)
                                .frame(height: 20)
                            
                            Spacer()
                            // Bar
                            let maxValue = viewModel.enrollmentTrends.map { $0.value }.max() ?? 1
                            let barHeight = maxValue > 0 ? CGFloat(data.value) / CGFloat(maxValue) * 120 : 0
                            
                            RoundedRectangle(cornerRadius: 6)
                                .fill(data.value == maxValue ? themeManager.colors.accentBlue : themeManager.colors.accentBlue.opacity(0.3))
                                .frame(height: max(barHeight, data.value > 0 ? 20 : 0))
                            
                            // Month Label
                            Text(data.month)
                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                }
                .frame(height: 200)
                .padding()
                .background(themeManager.colors.cardBackground.opacity(0.6)) // Dark card bg
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
        }
    }
    

    
    // MARK: - Bottom Action Bar
    private var bottomActionBar: some View {
        HStack(spacing: 16) {
            Button(action: {
                showFilterSheet = true
            }) {
                HStack {
                    Image(systemName: "line.3.horizontal.decrease")
                    Text("Filter Data")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(themeManager.colors.cardBackground)
                .foregroundColor(themeManager.colors.textPrimary)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
            
            Button(action: {
                showExportSheet = true
            }) {
                HStack {
                    Image(systemName: "square.and.arrow.down")
                    Text("Export Report")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(themeManager.colors.accentBlue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
        .padding()
        .background(themeManager.colors.backgroundAlt.opacity(0.95))
        .cornerRadius(20, corners: [.topLeft, .topRight])
        .shadow(color: themeManager.colors.textPrimary.opacity(0.1), radius: 10, x: 0, y: -5)
    }
}

// MARK: - Helper Components

struct AnalyticsStatCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let stat: AnalyticsStat
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: stat.icon)
                    .font(.title3)
                    .foregroundColor(themeManager.colors.accentBlue)
                
                Spacer()
                
                Text(stat.formattedGrowth)
                    .font(.caption.weight(.bold))
                    .foregroundColor(stat.growth >= 0 ? themeManager.colors.statusSuccess : Color.red)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(stat.title)
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                Text(stat.value)
                    .font(.title2.weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground.opacity(0.6)) // Glass/Dark Card
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

struct CoursePerformanceRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let course: CoursePerformance
    
    var body: some View {
        HStack(spacing: 12) {
            // Course Icon/Thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(course.color.opacity(0.2))
                    .frame(width: 48, height: 48)
                Image(systemName: course.iconSystemName)
                    .font(.title3)
                    .foregroundColor(course.color)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(course.name)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                HStack {
                    Text("Completion Rate")
                        .font(.caption2)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Spacer()
                    Text(String(format: "%.0f%%", course.completionRate * 100))
                        .font(.caption2.weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 4)
                        
                        RoundedRectangle(cornerRadius: 2)
                            .fill(themeManager.colors.accentBlue)
                            .frame(width: geo.size.width * CGFloat(course.completionRate), height: 4)
                    }
                }
                .frame(height: 4)
                
                Text("AVG SCORE: \(course.avgScore)%")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(themeManager.colors.textMuted)
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground.opacity(0.4))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor.opacity(0.5), lineWidth: 0.5)
        )
    }
}




