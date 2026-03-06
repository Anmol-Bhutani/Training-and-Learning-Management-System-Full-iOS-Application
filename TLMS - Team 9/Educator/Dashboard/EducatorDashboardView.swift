
import SwiftUI

struct EducatorDashboardView: View {
    @StateObject private var vm = EducatorDashboardViewModel()
    @ObservedObject private var navManager = AssistantNavigationManager.shared

    var body: some View {
        ZStack {
            Color.dashboardBackground
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        HStack(spacing: 12) {
                            if let avatarUrl = vm.avatarUrl, let url = URL(string: avatarUrl) {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    } else {
                                        Image(systemName: "person.circle.fill")
                                            .resizable()
                                            .foregroundColor(.gray)
                                    }
                                }
                                .frame(width: 40, height: 40)
                                .clipShape(Circle())
                                .onTapGesture {
                                    navManager.navigate(to: .educatorProfile)
                                }
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 40, height: 40)
                                    .foregroundColor(.gray)
                                    .background(Color.white)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: 1))
                                    .onTapGesture {
                                        navManager.navigate(to: .educatorProfile)
                                    }
                            }
                            
                            Text("Insights")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                        }
                                               
                        Spacer()
                        

                    }
                    .padding(.top, 10)
                    
                    // Error / Loading
                    if let error = vm.errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                    
                    if vm.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                    
                    // Top Metrics
                    HStack(spacing: 16) {
                        NavigationLink(destination: EnrolledStudentsView(course: nil, isNavigable: false)) {
                            EducatorMetricCard(
                                title: "TOTAL\nENROLLMENTS",
                                value: "\(vm.stats.total_enrollments)",
                                trend: nil,
                                trendColor: nil,
                                iconName: "person.3.fill",
                                actionText: nil
                            )
                        }
                        
                        EducatorMetricCard(
                            title: "ACTIVE\nLEARNERS",
                            value: "\(vm.stats.active_learners)",
                            trend: nil,
                            trendColor: nil,
                            iconName: "person.3.fill"
                        )
                    }
                    

                    

                    
                    // Top Active Courses
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Top Active Courses")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        // Chart
                        if vm.donutData.isEmpty {
                            Text("No courses enrolled yet.")
                                .foregroundColor(.gray)
                                .font(.caption)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading)
                        } else {
                            DonutChart(
                                data: vm.donutData,
                                title: "Total",
                                total: "\(vm.stats.total_enrollments)"
                            )
                        }
                    }
                    
                    // Learner Engagement Trend
                    if !vm.lineData.isEmpty {
                        LineChart(
                            data: vm.lineData,
                            title: "Learner Engagement (Last 7 Days)",
                            subtitle: "Active learners per day",
                            lineColor: Color(hex: "#00E05E")
                        )
                    } else {
                        // Optional: Show placeholder or nothing
                        Text("No engagement data available.")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .padding()
                    }
                    
                    // My Courses Link
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Student Performance")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text("Track student progress and engagement across all courses.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        
                        NavigationLink(destination: CourseListView()) {
                            HStack {
                                Text("View All")
                                    .fontWeight(.semibold)
                                Image(systemName: "arrow.right")
                            }
                            .foregroundColor(Color(hex: "#00C2FF"))
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.dashboardCard)
                    .cornerRadius(16)
                    
                    // Bottom Tab Bar Placeholder Spacing
                    Spacer().frame(height: 60)
                }
                .padding()
            }
        }
        .task {
            await vm.loadDashboard()
        }
    }
}

// MARK: - Subcomponents

struct EducatorMetricCard<Content: View>: View {
    let title: String
    let value: String
    let trend: String?
    let trendColor: Color?
    let iconName: String
    let actionText: String?
    let customContent: Content?
    
    init(title: String, value: String, trend: String? = nil, trendColor: Color? = nil, iconName: String, actionText: String? = nil, @ViewBuilder customContent: () -> Content = { EmptyView() }) {
        self.title = title
        self.value = value
        self.trend = trend
        self.trendColor = trendColor
        self.iconName = iconName
        self.actionText = actionText
        self.customContent = customContent()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                Image(systemName: iconName)
                    .foregroundColor(Color(hex: "#00C2FF")) // Adjust color as needed
            }
            
            Text(value)
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.white)
            
            HStack {
                if let trend = trend, let trendColor = trendColor {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.right")
                        Text(trend)
                    }
                    .font(.caption)
                    .foregroundColor(trendColor)
                }
                
                if let customContent = customContent {
                    customContent
                }
                
                Spacer()
                
                if let actionText = actionText {
                    Text(actionText)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(Color(hex: "#00C2FF"))
                }
            }
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
    }
}

struct ParticipationRow: View {
    let title: String
    let percentage: Double
    let completedCount: Int
    let totalCount: Int
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(Int(percentage * 100))%")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 6)
                    
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * percentage, height: 6)
                }
            }
            .frame(height: 6)
            
            Text("\(completedCount) of \(totalCount) students completed")
                .font(.caption)
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(12)
    }
}
