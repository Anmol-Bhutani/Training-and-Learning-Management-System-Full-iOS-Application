//
//  GroupDetailView.swift
//  TLMS - Team 9
//
//  Redesigned by Antigravity AI.
//

import SwiftUI
import Combine
import Supabase

struct GroupDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let group: CommunityGroup
    @StateObject private var viewModel: GroupDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var messageText = ""
    @State private var showCreatePost = false
    @State private var selectedTab: GroupTab = .feed
    @State private var showShareSheet = false
    @State private var memberSearchText = ""
    @State private var memberSortOption: MemberSortOption = .recent
    @State private var showDeleteAlert = false
    
    enum GroupTab: String, CaseIterable {
        case feed = "Feed"
        case members = "Members"
    }
    
    enum MemberSortOption: String, CaseIterable {
        case recent = "Recent Activity"
        case name = "Name" // Alphabetical
    }
    
    init(group: CommunityGroup) {
        self.group = group
        _viewModel = StateObject(wrappedValue: GroupDetailViewModel(group: group))
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                Divider().overlay(themeManager.colors.borderColor)
                
                ScrollView {
                    VStack(spacing: 0) {
                        communityInfoSection
                        
                        // Custom Tabs
                        HStack(spacing: 0) {
                            ForEach(GroupTab.allCases, id: \.self) { tab in
                                Button {
                                    withAnimation {
                                        selectedTab = tab
                                    }
                                    if tab == .members && viewModel.members.isEmpty {
                                        Task { await viewModel.loadMembers() }
                                    }
                                } label: {
                                    VStack(spacing: 8) {
                                        Text(tab.rawValue)
                                            .font(.headline)
                                            .fontWeight(selectedTab == tab ? .bold : .medium)
                                            .foregroundColor(selectedTab == tab ? themeManager.colors.accentBlue : themeManager.colors.textSecondary)
                                        
                                        Rectangle()
                                            .fill(selectedTab == tab ? themeManager.colors.accentBlue : Color.clear)
                                            .frame(height: 3)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.top, 16)
                        .background(themeManager.colors.background)
                        
                        Divider()
                            .overlay(themeManager.colors.borderColor)
                        
                        // Content
                        if selectedTab == .feed {
                            if viewModel.isLoadingPosts {
                                ProgressView().tint(themeManager.colors.textPrimary).padding(.top, 40)
                            } else if viewModel.posts.isEmpty {
                                emptyActivityView
                            } else {
                                activitySection
                            }
                        } else {
                            membersListSection
                        }
                    }
                }
                .refreshable {
                    await viewModel.refresh()
                }
            }
            
            // FAB
            if group.isJoined == true {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            showCreatePost = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(width: 48, height: 48) // Reduced size from 56
                                .background(themeManager.colors.accentBlue)
                                .clipShape(Circle())
                                .shadow(color: themeManager.colors.accentBlue.opacity(0.3), radius: 4)
                        }
                        .padding(.trailing, 20)
                        .padding(.bottom, 90) // Increased to 90 to avoid overlap with Global AI FAB
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(true)
        .sheet(isPresented: $showCreatePost) {
            CreatePostView(group: group, onPostCreated: { post in
                viewModel.posts.insert(post, at: 0)
            })
            .environmentObject(themeManager)
        }
        .alert("Delete Community?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                viewModel.deleteGroup { success in
                    if success { dismiss() }
                }
            }
        } message: {
            Text("You are the creator of this group. Leaving will permanently delete the community and all its content. This action cannot be undone.")
        }
        .onAppear {
            Task {
                await viewModel.refresh()
            }
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Back")
                }
                .foregroundColor(themeManager.colors.accentBlue)
                .font(.system(size: 17, weight: .medium))
            }
            
            Spacer()
            
            Text(viewModel.group.name)
                .font(.headline)
                .foregroundColor(themeManager.colors.textPrimary)
                .lineLimit(1)
            
            Spacer()
            
            Menu {
                // Share Group
                if let url = URL(string: "https://tlms-team9.app/group/\(viewModel.group.id)") {
                    ShareLink(item: url, message: Text("Join \(viewModel.group.name) on TLMS!")) {
                        Label("Share Group", systemImage: "square.and.arrow.up")
                    }
                } else {
                    Button(action: { showShareSheet = true }) {
                        Label("Share Group", systemImage: "square.and.arrow.up")
                    }
                }

                // Removed Mute/Report as per user request
                if viewModel.group.isJoined == true {
                    NavigationLink(destination: GroupSettingsView(viewModel: viewModel).environmentObject(themeManager)) {
                        Label("Group Settings", systemImage: "gearshape")
                    }
                    
                    Button(role: .destructive, action: {
                        Task {
                            let currentUserId = try? await AuthService.shared.currentUserID()
                            if viewModel.group.createdBy == currentUserId {
                                // Admin attempting to leave -> Prompt Delete
                                showDeleteAlert = true
                            } else {
                                // Regular member -> Leave
                                await viewModel.leaveGroup()
                                dismiss()
                            }
                        }
                    }) {
                        Label("Leave Group", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .frame(width: 34, height: 34)
            }
        }
        .padding()
        .background(themeManager.colors.background.opacity(0.8))
    }
    
    // MARK: - Community Info Section
    private var communityInfoSection: some View {
        VStack(spacing: 12) {
            // Icon
            if let urlString = viewModel.group.avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                     themeManager.colors.textMuted.opacity(0.3)
                }
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(themeManager.colors.borderColor, lineWidth: 1))
            } else {
                 RoundedRectangle(cornerRadius: 16)
                    .fill(themeManager.colors.accentBlue.opacity(0.2))
                    .frame(width: 80, height: 80)
                    .overlay {
                        Image(systemName: "person.2.circle.fill")
                            .font(.largeTitle)
                            .foregroundColor(themeManager.colors.accentBlue)
                    }
            }
            
            VStack(spacing: 4) {
                Text(viewModel.group.name)
                    .font(.title3.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("\(viewModel.membersCount) Members")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                if let desc = viewModel.group.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .lineLimit(2)
                }
            }
            
            // Join Button if not joined
            if viewModel.group.isJoined != true {
                Button {
                    Task { await viewModel.joinGroup() }
                } label: {
                    Text("Join Group")
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(20)
                }
                .padding(.top, 8)
            }
        }
        .padding()
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            // Icon
            if let urlString = group.avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    themeManager.colors.textMuted.opacity(0.3)
                }
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: [themeManager.colors.accentBlue, themeManager.colors.accentPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 80, height: 80)
                    .overlay {
                        Text(String(group.name.prefix(1)).uppercased())
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)
                    }
            }
            
            VStack(spacing: 4) {
                Text(group.name)
                    .font(.title3.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("\(viewModel.membersCount) Members")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                if let desc = group.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .lineLimit(2)
                }
            }
        }
        .padding()
    }
    
    // MARK: - Empty Feed
    private var emptyFeed: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 60)
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundColor(themeManager.colors.textMuted)
            Text("No posts yet")
                .font(.title3.bold())
                .foregroundColor(themeManager.colors.textPrimary)
            Text("Be the first to start the conversation!")
                .foregroundColor(themeManager.colors.textSecondary)
            Spacer()
        }
    }
    
    // MARK: - Message Input Bar
    private var messageInputBar: some View {
        HStack(spacing: 12) {
            TextField("Type a message...", text: $messageText)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(themeManager.colors.inputBackground)
                .cornerRadius(24)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Button {
                // Send message action
                guard !messageText.isEmpty else { return }
                Task {
                    // Add post logic here
                    messageText = ""
                }
            } label: {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(messageText.isEmpty ? themeManager.colors.cardBackground : themeManager.colors.accentBlue)
                    .clipShape(Circle())
            }
            .disabled(messageText.isEmpty)
        }
        .padding()
        .background(themeManager.colors.cardBackground.opacity(0.95))
    }
    
    // MARK: - Activity Section
    private var activitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header removed as per request

            
            LazyVStack(spacing: 16) {
                ForEach($viewModel.posts) { $post in
                    PostCardView(
                        post: $post, 
                        onLike: { viewModel.toggleLike(for: $post.wrappedValue) }, 
                        onShare: {},
                        onDelete: ($post.wrappedValue.authorId == viewModel.currentUserId || viewModel.group.createdBy == viewModel.currentUserId) ? {
                            viewModel.deletePost(post: $post.wrappedValue)
                        } : nil
                    )
                    .environmentObject(themeManager)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 80) // Add padding for FAB
        }
    }
    
    private var emptyActivityView: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 40)
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundColor(themeManager.colors.textMuted)
            Text("No posts yet")
                .font(.title3.bold())
                .foregroundColor(themeManager.colors.textPrimary)
            Text("Be the first to start the conversation!")
                .foregroundColor(themeManager.colors.textSecondary)
            Spacer()
        }
    }
    
    // Removed feedList as it was unused and duplicated logic

    
    // MARK: - Members List Section
    private var membersListSection: some View {
        VStack(spacing: 0) {
            // Search & Filter
            HStack {
                SearchBar(text: $memberSearchText, placeholder: "Search members...")
                
                Menu {
                    Picker("Sort By", selection: $memberSortOption) {
                        ForEach(MemberSortOption.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.title2)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
            .padding()
            
            // Member List
            LazyVStack(spacing: 0) {
                if filteredMembers.isEmpty {
                    VStack(spacing: 12) {
                        Spacer().frame(height: 40)
                        Image(systemName: "person.slash")
                            .font(.largeTitle)
                            .foregroundColor(themeManager.colors.textMuted)
                        Text("No members found")
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                } else {
                    ForEach(filteredMembers) { member in
                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                // Avatar
                                if let urlString = member.avatarUrl, let url = URL(string: urlString) {
                                    AsyncImage(url: url) { image in
                                        image.resizable().scaledToFill()
                                    } placeholder: {
                                        Color.gray.opacity(0.3)
                                    }
                                    .frame(width: 40, height: 40)
                                    .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.circle.fill")
                                        .resizable()
                                        .frame(width: 40, height: 40)
                                        .foregroundColor(themeManager.colors.textMuted)
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(member.name)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(themeManager.colors.textPrimary)
                                    
                                    // Activity Status
                                    if member.isActive {
                                        Text("Active now")
                                            .font(.caption)
                                            .foregroundColor(themeManager.colors.statusSuccess)
                                    } else {
                                        Text(formatJoinDate(member.joinedAt))
                                            .font(.caption)
                                            .foregroundColor(themeManager.colors.textMuted)
                                    }
                                }
                                
                                Spacer()
                                
                                // Admin Actions Menu
                                if let currentUserId = viewModel.currentUserId, group.createdBy == currentUserId && member.id != group.createdBy {
                                    Menu {
                                        Button(role: .destructive) {
                                            Task { await viewModel.removeMember(userId: member.id) }
                                        } label: {
                                            Label("Remove from Group", systemImage: "person.badge.minus")
                                        }
                                    } label: {
                                        Image(systemName: "ellipsis")
                                            .foregroundColor(themeManager.colors.textMuted)
                                            .frame(width: 30, height: 30)
                                    }
                                    .padding(.horizontal, 4)
                                }
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal)
                            
                            Divider().padding(.leading, 68).opacity(0.5)
                        }
                    }
                }
            }
        }
    }
    
    private var filteredMembers: [CommunityMemberProfile] {
        let sorted: [CommunityMemberProfile]
        switch memberSortOption {
        case .recent:
            // Sort by active first, then joined date
            sorted = viewModel.members.sorted { 
                if $0.isActive && !$1.isActive { return true }
                if !$0.isActive && $1.isActive { return false }
                return $0.joinedAt > $1.joinedAt
            }
        case .name:
            sorted = viewModel.members.sorted { $0.name < $1.name }
        }
        
        if memberSearchText.isEmpty {
            return sorted
        } else {
            return sorted.filter { $0.name.localizedCaseInsensitiveContains(memberSearchText) }
        }
    }
    
    private func formatJoinDate(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return "Joined today"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Joined " + formatter.localizedString(for: date, relativeTo: Date())
    }
    
    // MARK: - Helpers
    private func formatRelativeTime(from date: Date?) -> String {
        guard let date = date else { return "now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    private func getColorForUser(_ name: String) -> Color {
        let colors: [Color] = [.orange, .purple, .green, .pink, .cyan, .yellow]
        let hash = abs(name.hashValue)
        return colors[hash % colors.count]
    }
}

