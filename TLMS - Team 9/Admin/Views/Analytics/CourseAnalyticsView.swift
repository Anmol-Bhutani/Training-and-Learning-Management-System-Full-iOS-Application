import SwiftUI

struct CourseAnalyticsView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel: CourseAnalyticsViewModel
    
    init(courseName: String) {
        _viewModel = StateObject(wrappedValue: CourseAnalyticsViewModel(courseName: courseName))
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
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Course Overview Card
                        courseOverviewCard
                        
                        // Key Metrics
                        metricsGrid
                        
                        // Enrollment Trends
                        enrollmentTrendsSection
                        
                        // Module Completion
                        moduleCompletionSection
                        
                        // Bottom Padding
                        Color.clear.frame(height: 20)
                    }
                    .padding(.horizontal)
                }
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await viewModel.loadCourseAnalytics()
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
            
            Spacer()
            
            Text("Course Analytics")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Button(action: {
                // No functionality required
            }) {
                Image(systemName: "square.and.arrow.up")
                    .foregroundColor(themeManager.colors.textSecondary)
                    .font(.system(size: 20))
            }
        }
    }
    
    // MARK: - Course Overview Card
    private var courseOverviewCard: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                // Badge
                Text(viewModel.course.status.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(themeManager.colors.statusSuccess.opacity(0.2))
                    .foregroundColor(themeManager.colors.statusSuccess)
                    .cornerRadius(4)
                
                Text(viewModel.course.name)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                
                HStack(spacing: 12) {
                    Label(viewModel.course.category, systemImage: "square.grid.2x2.fill")
                    Label(viewModel.course.level, systemImage: "chart.bar.fill")
                }
                .font(.caption)
                .foregroundColor(themeManager.colors.textSecondary)
                .padding(.top, 4)
            }
            
            Spacer()
            
            // Thumbnail Placeholder
            RoundedRectangle(cornerRadius: 12)
                .fill(themeManager.colors.primaryGradient)
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(themeManager.colors.textMuted)
                )
        }
        .padding(20)
        .background(themeManager.colors.cardBackground.opacity(0.6))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    // MARK: - Metrics Grid
    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(viewModel.metrics, id: \.id) { metric in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(metric.title)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(themeManager.colors.textSecondary)
                            .lineLimit(2)
                        
                        Spacer()
                        
                        if let icon = metric.iconName {
                            Image(systemName: icon)
                                .font(.caption)
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                    }
                    
                    Text(metric.value)
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    if let sub = metric.subValue, let isPos = metric.isPositive {
                        HStack(spacing: 4) {
                            Image(systemName: isPos ? "arrow.up.right" : "arrow.down.right")
                            Text(sub)
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(isPos ? themeManager.colors.statusSuccess : themeManager.colors.statusDanger)
                    }
                }
                .padding(16)
                .background(themeManager.colors.cardBackground.opacity(0.6))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Enrollment Trends Section
    private var enrollmentTrendsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Enrollment Trends")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text("LAST 6 MONTHS")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                Text("+15.4%")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(themeManager.colors.accentBlue.opacity(0.2))
                    .foregroundColor(themeManager.colors.accentBlue)
                    .cornerRadius(8)
            }
            
            // Graph View
            ChartShape(data: viewModel.trendData)
                .stroke(themeManager.colors.accentBlue, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .frame(height: 100)
                .background(
                    LinearGradient(gradient: Gradient(colors: [themeManager.colors.accentBlue.opacity(0.2), Color.clear]), startPoint: .top, endPoint: .bottom)
                        .mask(ChartShape(data: viewModel.trendData, closed: true))
                )
            
            // Months Labels Placeholder
            HStack {
                ForEach(viewModel.monthLabels, id: \.self) { month in
                    Text(month)
                        .frame(maxWidth: .infinity)
                }
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding(20)
        .background(themeManager.colors.cardBackground.opacity(0.6))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    // MARK: - Module Completion Section
    private var moduleCompletionSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Module Completion")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text("PERFORMANCE BY MODULE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                Text("Avg \(viewModel.averageCompletion)%")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
            }
            
            VStack(spacing: 16) {
                ForEach(viewModel.modules, id: \.id) { module in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(module.name)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                            Text("\(Int(module.percentage * 100))%")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(themeManager.colors.textPrimary.opacity(0.1))
                                    .frame(height: 6)
                                
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(themeManager.colors.accentBlue)
                                    .frame(width: geo.size.width * CGFloat(module.percentage), height: 6)
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
        .padding(20)
        .background(themeManager.colors.cardBackground.opacity(0.6))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - Shapes
struct ChartShape: Shape {
    let data: [Double]
    var closed: Bool = false
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard data.count > 1 else { return path }
        
        let stepX = rect.width / CGFloat(data.count - 1)
        let maxData = data.max() ?? 1.0
        let minData = data.min() ?? 0.0
        let range = maxData - minData == 0 ? 1.0 : maxData - minData
        
        let points = data.enumerated().map { index, value in
            CGPoint(
                x: CGFloat(index) * stepX,
                y: rect.height - (CGFloat(value - minData) / CGFloat(range) * rect.height)
            )
        }
        
        path.move(to: points[0])
        
        // Simple smoothing (catmull-rom or just straight lines? User asked for smooth, simple quad curve is easier)
        // For simplicity/dependability in swiftui, straight lines with round joins look okay, but let's try a simple curve
        for i in 1..<points.count {
            let p1 = points[i-1]
            let p2 = points[i]
            let mid = CGPoint(x: (p1.x + p2.x)/2, y: (p1.y + p2.y)/2)
            path.addQuadCurve(to: mid, control: CGPoint(x: (p1.x + mid.x)/2, y: p1.y)) // Very rough smoothing
            path.addLine(to: p2)
        }
        
        if closed {
            path.addLine(to: CGPoint(x: rect.width, y: rect.height))
            path.addLine(to: CGPoint(x: 0, y: rect.height))
            path.closeSubpath()
        }
        
        return path
    }
}
