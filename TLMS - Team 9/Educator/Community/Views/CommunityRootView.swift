//
//  CommunityRootView.swift
//  TLMS - Team 9
//
//  Redesigned by Antigravity AI.
//

import SwiftUI
import Foundation

// MARK: - Community Filter Enum
enum CommunityFilter: String, CaseIterable {
    case all = "All Groups"
    case recentlyActive = "Recently Active"
}

struct CommunityRootView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject private var vm = CommunityViewModel.shared // Changed from StateObject to ObservedObject
    @State private var showCreateGroup = false
    @State private var selectedFilter: CommunityFilter = .all
    @State private var sortOption: String = "Recent"
    @State private var groupToJoin: CommunityGroup?
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                themeManager.colors.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    
                    // HEADER
                    HStack {
                        Text("Community")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(themeManager.colors.textPrimary)
                        Spacer()
                        
                        Button {
                            showCreateGroup = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 30))
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 12)

                    // Extra Space
                    Spacer().frame(height: 10)

                    // SEARCH BAR
                    SearchBar(text: $vm.searchText, placeholder: "Search groups...")
                        .padding(.horizontal)
                        .padding(.bottom, 10)
                        .environmentObject(themeManager)

                    // RESULTS
                    if filteredGroups.isEmpty && vm.joinedGroups.isEmpty {
                        Spacer()
                        if vm.isLoading {
                            ProgressView()
                                .tint(themeManager.colors.textPrimary)
                        } else if !vm.searchText.isEmpty {
                            VStack(spacing: 8) {
                                Text("No Results Found")
                                    .font(.headline)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                Text("Try searching something else.")
                                    .font(.subheadline)
                                    .foregroundColor(themeManager.colors.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                        } else {
                            // Empty State
                            CommunityEmptyView {
                                showCreateGroup = true
                            }
                        }
                        Spacer(minLength: 80)
                    } else {
                        // Groups List
                        ScrollView {
                            VStack(spacing: 12) {
                                // Show joined groups section if any
                                if !vm.joinedGroups.isEmpty {
                                    joinedGroupsSection
                                }
                                
                                // Always show discover section so user can access "View All"
                                discoverSection
                                
                                // All groups as cards
                                ForEach(filteredGroups) { group in
                                    CommunityCard(
                                        group: group,
                                        isJoined: group.isJoined ?? false,
                                        onJoin: {
                                            groupToJoin = group
                                        }
                                    )
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showCreateGroup) {
                CreateGroupView(vm: vm)
                    .environmentObject(themeManager)
            }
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
            .onChange(of: showCreateGroup) { newValue in
                if !newValue {
                    print("🔄 Returned from Create Group, force refreshing...")
                    Task { await vm.refresh() }
                }
            }
            .navigationDestination(item: $vm.selectedGroup) { group in
                GroupDetailView(group: group)
                    .environmentObject(themeManager)
            }
            .refreshable {
                await vm.refresh()
            }
            .onAppear {
                Task { await vm.refresh() }
            }
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Text("Community")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Spacer()
            
            // Sort Menu
            Menu {
                Button(action: { sortOption = "Recent" }) {
                    Label("Recent", systemImage: sortOption == "Recent" ? "checkmark" : "")
                }
                Button(action: { sortOption = "Name" }) {
                    Label("Name", systemImage: sortOption == "Name" ? "checkmark" : "")
                }
                Button(action: { sortOption = "Most Active" }) {
                    Label("Most Active", systemImage: sortOption == "Most Active" ? "checkmark" : "")
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(AppColors.cardBackground)
                    .clipShape(Circle())
            }
            
            // Create Button
            Button {
                showCreateGroup = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(AppColors.accentBlue)
                    .clipShape(Circle())
            }
        }
    }

    // GROUP CARD REMOVED - Replaced by CommunityCard struct
    
    // MARK: - Joined Groups Section
    private var joinedGroupsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section Header
            HStack {
                Text("Groups You've Joined")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("\(vm.joinedGroups.count)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppColors.cardBackground)
                    .clipShape(Capsule())
                
                Spacer()
                
                NavigationLink(destination: JoinedCommunitiesView()) {
                    Text("See All")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.accentBlue)
                }
            }
            

            
            // Joined Groups List - Using Premium Card Style
            VStack(spacing: 14) {
                ForEach(filteredJoinedGroups.prefix(3)) { group in
                    Button {
                        vm.selectedGroup = group
                    } label: {
                        CommunityCard(group: group, isJoined: true, onJoin: {})
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }
    
    // MARK: - Discover Section
    private var discoverSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section Header
            HStack {
                Text("Discover More")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                NavigationLink(destination: DiscoverCommunitiesView()) {
                    Text("View All")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.accentBlue)
                }
            }
            
            // New Vertical List style for simplified Discover section
            VStack(spacing: 14) {
                if vm.discoverGroups.isEmpty {
                    Text("No new communities to join")
                        .font(.subheadline)
                        .foregroundColor(AppColors.textMuted)
                        .padding(.vertical, 8)
                } else {
                    ForEach(vm.discoverGroups.prefix(3)) { group in
                        CommunityCard(
                            group: group,
                            isJoined: false,
                            onJoin: {
                                groupToJoin = group
                            }
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 60)
            
            Image(systemName: "person.3.fill")
                .font(.system(size: 50))
                .foregroundColor(AppColors.textMuted)
            
            Text("No Communities Yet")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("Create a group or discover communities to join")
                .font(.subheadline)
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: { showCreateGroup = true }) {
                Text("Create Community")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(AppColors.accentBlue)
                    .cornerRadius(12)
            }
            .padding(.top, 8)
            
            Spacer()
        }
    }
    
    // MARK: - Helpers
    private var filteredJoinedGroups: [CommunityGroup] {
        let joined = vm.joinedGroups
        switch selectedFilter {
        case .all:
            return joined
        case .recentlyActive:
            // Sort by Last Activity (falling back to CreatedAt)
            return joined.sorted {
                let date1 = $0.lastActivityAt ?? $0.createdAt ?? Date.distantPast
                let date2 = $1.lastActivityAt ?? $1.createdAt ?? Date.distantPast
                return date1 > date2
            }
        }
    }
    
    private func getLastMessage(for group: CommunityGroup) -> String {
        // Use group description as preview text
        return group.description ?? "Tap to open..."
    }
    
    private func getLastMessageTime(for group: CommunityGroup) -> String {
        // Show relative time from group creation date
        guard let date = group.createdAt else { return "now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    // MARK: - Filtered Groups
    private var filteredGroups: [CommunityGroup] {
        let list: [CommunityGroup]
        if vm.searchText.isEmpty {
            list = vm.sortedGroups
            // Remove groups that are already in the "Joined" section
            return list.filter { $0.isJoined != true }
        } else {
            return vm.groups.filter { group in
                group.name.localizedCaseInsensitiveContains(vm.searchText) ||
                (group.description?.localizedCaseInsensitiveContains(vm.searchText) ?? false) ||
                (group.category?.localizedCaseInsensitiveContains(vm.searchText) ?? false)
            }
        }
    }
}
// MARK: - Shared Community Card (Compact Version)
struct CommunityCard: View {
    let group: CommunityGroup
    let isJoined: Bool
    let onJoin: () -> Void
    @EnvironmentObject var themeManager: ThemeManager
    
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
                HStack {
                    Text(group.name)
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if isJoined {
                        Text(getLastMessageTime(for: group))
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                }
                
                Text(group.description ?? "Join logic to connect.")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    Text(group.category ?? "General")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(themeManager.colors.accentBlue.opacity(0.1))
                        .cornerRadius(4)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textMuted)
                    
                    HStack(spacing: 2) {
                        Image(systemName: "person.2.fill")
                            .font(.caption2)
                        Text("\(group.membersCount ?? 0)")
                            .font(.caption)
                    }
                    .foregroundColor(themeManager.colors.textMuted)
                }
            }
            
            // Join Button (Compact)
            if !isJoined {
                Button(action: onJoin) {
                    Text("Join")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(12)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    private func getLastMessageTime(for group: CommunityGroup) -> String {
        guard let date = group.createdAt else { return "now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    private var categoryColor: Color {
        switch (group.category ?? "").lowercased() {
        case "technology": return .blue
        case "science": return .cyan
        case "arts": return .indigo
        case "education": return .green
        case "sports": return .orange
        case "lifestyle": return .purple
        default: return themeManager.colors.accentBlue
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
