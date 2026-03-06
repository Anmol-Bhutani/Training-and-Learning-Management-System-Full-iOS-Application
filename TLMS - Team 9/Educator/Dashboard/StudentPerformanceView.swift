
import SwiftUI

struct StudentPerformanceView: View {
    @Environment(\.presentationMode) var presentationMode
    
    // Inputs from Navigation
    let studentName: String
    let courseTitle: String
    let studentID: String
    let courseID: UUID?
    
    @StateObject private var vm: StudentPerformanceViewModel
    
    init(studentName: String, courseTitle: String, studentID: String, courseID: UUID?) {
        self.studentName = studentName
        self.courseTitle = courseTitle
        self.studentID = studentID
        self.courseID = courseID
        self._vm = StateObject(wrappedValue: StudentPerformanceViewModel(studentID: studentID, courseID: courseID))
    }
    
    var body: some View {
        ZStack {
            Color.dashboardBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                header
                
                // Content
                ScrollView {
                    if vm.isLoading {
                        ProgressView()
                            .padding(.top, 50)
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else if let error = vm.errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .padding(.top, 50)
                    } else {
                        content
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .task {
            await vm.loadPerformance()
        }
    }
    
    var header: some View {
        HStack {
            Button(action: {
                presentationMode.wrappedValue.dismiss()
            }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Text(courseTitle)
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            // Placeholder to center title
            Color.clear.frame(width: 24, height: 24)
        }
        .padding()
    }
    
    var content: some View {
        VStack(spacing: 24) {
            
            // Top Cards
            HStack(spacing: 16) {
                // Modules Completed
                VStack(alignment: .leading, spacing: 12) {
                    Text("MODULES COMPLETED")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                    
                    Text("\(vm.stats?.modulesCompleted ?? 0)/\(vm.stats?.totalModules ?? 4)")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.dashboardCard)
                .cornerRadius(16)
                
                // Time Spent
                VStack(alignment: .leading, spacing: 12) {
                    Text("TIME SPENT")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                    
                    Text(vm.stats?.timeSpent ?? "0h 0m")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.dashboardCard)
                .cornerRadius(16)
            }
            .padding(.horizontal)
            
            // Recent Activity Section
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Recent Activity")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("Last 30 Days")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.horizontal)
                
                if let stats = vm.stats, stats.totalQuizzes == 0 {
                    HStack {
                         Image(systemName: "info.circle")
                         Text("No quizzes available in this course.")
                    }
                    .font(.subheadline)
                    .foregroundColor(.orange)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                if let activities = vm.stats?.activities, !activities.isEmpty {
                    LazyVStack(spacing: 12) {
                        ForEach(activities) { activity in
                            ActivityRow(activity: activity)
                        }
                    }
                    .padding(.horizontal)
                } else {
                    Text("No recent activity found.")
                        .foregroundColor(.gray)
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 20)
                }
            }
            .padding(.vertical)
            .background(Color.dashboardCard.opacity(0.5)) // Slightly darker or card bg wrapped
            .cornerRadius(24)
            .padding(.horizontal, 8) // Outer padding for the whole section if desired, usually section spans full width or is card
        }
    }
}

struct ActivityRow: View {
    let activity: EducatorDashboardService.StudentActivity
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 48, height: 48)
                
                Image(systemName: iconName(for: activity.type))
                    .foregroundColor(iconColor(for: activity.type))
                    .font(.system(size: 20))
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                Text(formatDate(activity.date))
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Score
            if let score = activity.score {
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(score)%")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(scoreColor(score))
                    
                    Text(activity.status)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(scoreColor(score))
                }
            }
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
    }
    
    func iconName(for type: String) -> String {
        switch type {
        case "quiz": return "pencil.and.outline"
        case "assessment": return "doc.text.fill"
        case "course_status": return "graduationcap.fill"
        default: return "checkmark.circle.fill"
        }
    }
    
    func iconColor(for type: String) -> Color {
        switch type {
        case "assessment": return Color(hex: "#00C2FF") // Blue
        case "quiz": return Color(hex: "#8B5CF6") // Purple
        case "course_status": return .orange
        default: return .green
        }
    }
    
    func scoreColor(_ score: Int) -> Color {
        if score >= 90 { return Color(hex: "#8B5CF6") } // Excellent - Purple? Or Green?
        if score >= 80 { return Color(hex: "#00C2FF") } // Good - Blue
        if score >= 50 { return .yellow }
        return .red
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}
