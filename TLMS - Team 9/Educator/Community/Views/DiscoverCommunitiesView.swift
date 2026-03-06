//
//  DiscoverCommunitiesView.swift
//  TLMS - Team 9
//
//  Updated by Antigravity AI.
//

import SwiftUI

struct DiscoverCommunitiesView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var vm = CommunityViewModel.shared
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    
    // Use Department enum for exact matching with created groups
    var categories: [String] {
        ["All"] + Department.allCases.map { $0.rawValue }
    }
    
    var filteredCommunities: [CommunityGroup] {
        var result = vm.discoverGroups
        let query = searchText.lowercased().trimmingCharacters(in: .whitespaces)
        
        // Filter by search
        if !query.isEmpty {
            result = result.filter {
                $0.name.lowercased().contains(query) ||
                ($0.category ?? "").lowercased().contains(query) ||
                ($0.description ?? "").lowercased().contains(query)
            }
        }
        
        // Filter by category
        if selectedCategory != "All" {
            result = result.filter {
                ($0.category ?? "").lowercased() == selectedCategory.lowercased()
            }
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
                    
                    Text("Discover communities")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Spacer()
                    Spacer().frame(width: 50)
                }
                .padding(.horizontal)
                
                // MARK: - Search Bar
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppColors.textSecondary)
                    
                    ZStack(alignment: .leading) {
                        if searchText.isEmpty {
                            Text("Search communities...")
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
                
                // MARK: - Categories
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(categories, id: \.self) { category in
                            FilterChip(
                                title: category,
                                selected: selectedCategory == category,
                                action: { selectedCategory = category }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                
                // MARK: - Community List
                if vm.isLoading && filteredCommunities.isEmpty {
                    Spacer()
                    ProgressView()
                        .tint(.white)
                    Spacer()
                } else if filteredCommunities.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.textMuted)
                        Text("No communities found")
                            .font(.headline)
                            .foregroundColor(AppColors.textSecondary)
                        Text("Try a different search or category")
                            .font(.subheadline)
                            .foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            ForEach(filteredCommunities) { group in
                                DiscoverCommunityRow(
                                    group: group,
                                    onJoin: {
                                        groupToJoin = group
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .confirmationDialog(
            "Join \(groupToJoin?.name ?? "Group")?",
            isPresented: Binding(
                get: { groupToJoin != nil },
                set: { if !$0 { groupToJoin = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Join Group", role: .none) {
                if let group = groupToJoin {
                    Task { await vm.joinGroup(group) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Join \(groupToJoin?.name ?? "this group") to see posts and connect with members")
        }
    }
    
    @State private var groupToJoin: CommunityGroup?
}

// MARK: - Discover Community Row (Compact Version)
struct DiscoverCommunityRow: View {
    let group: CommunityGroup
    let onJoin: () -> Void
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(categoryColor)
                    .frame(width: 44, height: 44)
                
                Image(systemName: categoryIcon)
                    .foregroundColor(.white)
                    .font(.system(size: 20, weight: .semibold))
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(.headline)
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text(group.description ?? "Join logic to connect.")
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    Text(group.category ?? "General")
                        .font(.caption)
                        .foregroundColor(AppColors.accentBlue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppColors.accentBlue.opacity(0.1))
                        .cornerRadius(4)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(AppColors.textMuted)
                    
                    HStack(spacing: 2) {
                        Image(systemName: "person.2.fill")
                            .font(.caption2)
                        Text("\(group.membersCount ?? 0)")
                            .font(.caption)
                    }
                    .foregroundColor(AppColors.textMuted)
                }
            }
            
            Spacer()
            
            // Join Button (Compact)
            Button(action: onJoin) {
                Text("Join")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(AppColors.accentBlue)
                    .cornerRadius(8)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(12)
        .background(AppColors.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.borderColor, lineWidth: 1)
        )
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
}

// MARK: - Preview
struct DiscoverCommunitiesView_Previews: PreviewProvider {
    static var previews: some View {
        DiscoverCommunitiesView()
            .preferredColorScheme(.dark)
    }
}
