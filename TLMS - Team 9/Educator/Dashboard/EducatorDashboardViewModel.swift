
import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
final class EducatorDashboardViewModel: ObservableObject {
    
    @Published var stats: EducatorDashboardStats = .empty
    @Published var donutData: [ChartData] = []
    @Published var lineData: [LineChartData] = []
    @Published var avatarUrl: String?
   
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let chartColors: [Color] = [
        Color(hex: "#00C2FF"), // Blue
        Color(hex: "#00E05E"), // Green
        Color(hex: "#8B5CF6"), // Purple
        Color(hex: "#F59E0B")  // Orange
    ]
    
    func loadDashboard() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let userID = try await AuthService.shared.currentUserID()
            
            // Fetch Avatar
            struct ProfileResponse: Decodable { let avatar_url: String? }
            let profile: ProfileResponse? = try? await SupabaseService.shared.client
                .from("learnerprofiles")
                .select("avatar_url")
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            self.avatarUrl = profile?.avatar_url
            
            let fetchedStats = try await EducatorDashboardService.shared.fetchDashboardStats(educatorID: userID)
            self.stats = fetchedStats
            
            // Map Top Courses to ChartData
            self.donutData = fetchedStats.top_courses.enumerated().map { index, course in
                ChartData(
                    label: course.course_title,
                    value: Double(course.count),
                    color: chartColors[index % chartColors.count] // Cycle colors
                )
            }
            
            // Map Engagement Trend to LineChartData
            if fetchedStats.engagement_trend.isEmpty {
                 // Option: Show empty state or keep empty
                 self.lineData = []
            } else {
                 self.lineData = fetchedStats.engagement_trend.map {
                     LineChartData(label: $0.day_label, value: Double($0.active_count))
                 }
            }
            
        } catch {
            print("Error loading dashboard: \(error)")
            errorMessage = "Failed to load dashboard data: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}
