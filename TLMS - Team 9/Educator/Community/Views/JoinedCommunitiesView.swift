//
//  JoinedCommunitiesView.swift
//  TLMS - Team 9
//
//  Updated by Antigravity AI.
//

import SwiftUI

struct JoinedCommunitiesView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var vm = CommunityViewModel.shared
    @State private var searchText = ""
    @State private var selectedFilter = "All"
    
    let filters = ["All", "Recently Active", "Newest"]
    
    var filteredCommunities: [CommunityGroup] {
        var result = vm.joinedGroups
        
        // Filter by search text
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                ($0.category ?? "").localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Filter by selected filter
        switch selectedFilter {
        case "Recently Active":
            result = result.sorted {
                ($0.lastActivityAt ?? $0.createdAt ?? Date.distantPast) > ($1.lastActivityAt ?? $1.createdAt ?? Date.distantPast)
            }
        case "Newest":
             result = result.sorted { ($0.createdAt ?? Date.distantPast) > ($1.createdAt ?? Date.distantPast) }
        default:
            // "All" - default sort (usually creation or alphabetical)
            break
        }
        
        return result
    }
    
    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                
                // MARK: - Header
                HStack {
                    Button(action: { dismiss() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .foregroundColor(AppColors.accentBlue)
                        .font(.system(size: 17, weight: .medium))
                    }
                    
                    Spacer()
                    
                    Text("Joined communities")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    Spacer().frame(width: 50)
                }
                .padding(.horizontal)
                
                // MARK: - Search
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppColors.textSecondary)
                    
                    ZStack(alignment: .leading) {
                        if searchText.isEmpty {
                            Text("Search")
                                .foregroundColor(AppColors.textMuted)
                        }
                        TextField("", text: $searchText)
                            .foregroundColor(.white)
                            .tint(AppColors.accentBlue)
                    }
                    
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(AppColors.textSecondary)
                        }
                    }
                }
                .padding(12)
                .background(AppColors.inputBackground)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppColors.borderColor, lineWidth: 1)
                )
                .padding(.horizontal)
                
                // MARK: - Filters
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(filters, id: \.self) { filter in
                            FilterChip(
                                title: filter,
                                selected: selectedFilter == filter,
                                action: { selectedFilter = filter }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                
                // MARK: - Joined Communities List
                // MARK: - Joined Communities List
                if vm.isLoading && filteredCommunities.isEmpty {
                    Spacer()
                    ProgressView()
                        .tint(.white)
                    Spacer()
                } else if filteredCommunities.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "person.3.sequence")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.textMuted)
                        Text("No joined communities")
                            .font(.headline)
                            .foregroundColor(AppColors.textSecondary)
                        Text("Join a community to see it here")
                            .font(.subheadline)
                            .foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 1) {
                            ForEach(Array(filteredCommunities.enumerated()), id: \.element.id) { index, group in
                                NavigationLink(destination: GroupDetailView(group: group)) {
                                    JoinedCommunityRow(
                                        group: group,
                                        isFirst: index == 0,
                                        isLast: index == filteredCommunities.count - 1
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .background(AppColors.cardBackground.opacity(0.5))
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(AppColors.borderColor, lineWidth: 1)
                        )
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                    }
                    .refreshable {
                        await vm.refresh()
                    }
                }
                
                Spacer()
            }
        }
        .onAppear {
            Task { await vm.refresh() }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Joined Community Row
struct JoinedCommunityRow: View {
    let group: CommunityGroup
    let isFirst: Bool
    let isLast: Bool
    
    var body: some View {
        HStack(spacing: 14) {
            // Icon with online indicator
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [categoryColor, categoryColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: categoryIcon)
                            .foregroundColor(.white)
                            .font(.system(size: 24, weight: .bold))
                    )
                
                // Online indicator
                Circle()
                    .fill(Color.green)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(AppColors.background, lineWidth: 2)
                    )
                    .offset(x: 4, y: -4)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(group.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(formatRelativeTime(from: group.createdAt))
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.textMuted)
                }
                
                Text(group.description ?? "Tap to open...")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
            }
            
            Image(systemName: "chevron.right")
                .foregroundColor(AppColors.textMuted)
                .font(.system(size: 14))
        }
        .padding(14)
        .background(AppColors.cardBackground.opacity(0.3))
        .cornerRadius(isFirst ? 20 : 0, corners: [.topLeft, .topRight])
        .cornerRadius(isLast ? 20 : 0, corners: [.bottomLeft, .bottomRight])
    }
    
    private var categoryColor: Color {
        switch (group.category ?? "").lowercased() {
        case "technology": return .blue
        case "science": return .cyan
        case "arts": return .indigo
        case "education": return .green
        case "sports": return .orange
        case "lifestyle": return .purple
        default: return AppColors.accentBlue
        }
    }
    
    private var categoryIcon: String {
        switch (group.category ?? "").lowercased() {
        case "technology": return "chevron.left.slash.chevron.right"
        case "science": return "flask.fill"
        case "arts": return "paintpalette.fill"
        case "education": return "lightbulb.fill"
        case "sports": return "sportscourt.fill"
        case "lifestyle": return "heart.fill"
        default: return "person.3.fill"
        }
    }
    
    private func formatRelativeTime(from date: Date?) -> String {
        guard let date = date else { return "now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// Note: cornerRadius(_:corners:) and RoundedCorner are defined in ModuleRowView.swift

// MARK: - Preview
struct JoinedCommunitiesView_Previews: PreviewProvider {
    static var previews: some View {
        JoinedCommunitiesView()
            .preferredColorScheme(.dark)
    }
}
