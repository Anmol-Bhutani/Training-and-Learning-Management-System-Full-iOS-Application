import SwiftUI
import MapKit

struct RegionalAnalyticsView: View {
    @StateObject private var viewModel = RegionalAnalyticsViewModel()
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            if viewModel.isLoading {
                VStack(spacing: 24) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(themeManager.colors.accentBlue)
                    
                    Text("Loading Regional Data...")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            } else {
                VStack(spacing: 0) {
                    // Header
                    headerView
                    
                    if viewModel.regionalData.isEmpty {
                        emptyStateView
                    } else {
                        ScrollView {
                            VStack(spacing: 20) {
                                // Map View
                                mapSection
                                
                                // Regional Stats
                                regionalStatsSection
                            }
                            .padding()
                        }
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await viewModel.loadRegionalData()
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
            
            Text("Regional Distribution")
                .font(.system(.title2, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
                .padding(.leading, 8)
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "map")
                .font(.system(size: 60))
                .foregroundColor(themeManager.colors.textMuted)
            
            Text("No Location Data")
                .font(.headline)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Text("No users have shared their location yet.\nEncourage users to enable location sharing in their profile settings.")
                .font(.subheadline)
                .foregroundColor(themeManager.colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Map Section
    private var mapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("User Distribution Map")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Map(coordinateRegion: .constant(viewModel.mapRegion), annotationItems: viewModel.regionalData) { region in
                MapAnnotation(coordinate: region.coordinate) {
                    VStack(spacing: 4) {
                        Circle()
                            .fill(themeManager.colors.accentBlue)
                            .frame(width: 20 + CGFloat(region.totalUsers * 5), height: 20 + CGFloat(region.totalUsers * 5))
                            .overlay(
                                Text("\(region.totalUsers)")
                                    .font(.caption2.bold())
                                    .foregroundColor(.white)
                            )
                        
                        Text(region.region)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(themeManager.colors.cardBackground)
                            .cornerRadius(4)
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                }
            }
            .frame(height: 300)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            )
        }
    }
    
    // MARK: - Regional Stats
    private var regionalStatsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Regional Breakdown")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            ForEach(viewModel.regionalData) { region in
                RegionalStatCard(region: region)
                    .environmentObject(themeManager)
            }
        }
    }
}

// MARK: - Regional Stat Card
struct RegionalStatCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let region: RegionalUserCount
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(region.region)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(region.country)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                Text("\(region.totalUsers)")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.accentBlue)
            }
            
            Divider()
                .background(themeManager.colors.borderColor)
            
            HStack(spacing: 20) {
                StatBadge(icon: "person.fill", label: "Learners", count: region.learnerCount, color: .blue)
                StatBadge(icon: "graduationcap.fill", label: "Educators", count: region.educatorCount, color: .orange)
                if region.adminCount > 0 {
                    StatBadge(icon: "shield.fill", label: "Admins", count: region.adminCount, color: .purple)
                }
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

struct StatBadge: View {
    @EnvironmentObject var themeManager: ThemeManager
    let icon: String
    let label: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.caption)
            Text("\(count)")
                .font(.caption.bold())
                .foregroundColor(themeManager.colors.textPrimary)
            Text(label)
                .font(.caption2)
                .foregroundColor(themeManager.colors.textSecondary)
        }
    }
}
