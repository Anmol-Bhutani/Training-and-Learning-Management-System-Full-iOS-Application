
import Foundation
import SwiftUI
import Combine

@MainActor
class CommunityViewModel: ObservableObject {
    @Published var searchText = "" {
        didSet {
            // throttle or debounce could be added here
            if searchText != oldValue {
                Task { await performSearch() }
            }
        }
    }
    
    @Published var groups: [CommunityGroup] = []
    @Published var selectedGroup: CommunityGroup?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var sortOption: CommunitySortOption = .recentlyActive
    
    // Derived lists
    var joinedGroups: [CommunityGroup] {
        groups.filter { $0.isJoined == true }
    }
    
    var discoverGroups: [CommunityGroup] {
        groups.filter { $0.isJoined != true }
    }
    
    var sortedGroups: [CommunityGroup] {
        let list = groups
        switch sortOption {
        case .mostMembers:
            return list.sorted { ($0.membersCount ?? 0) > ($1.membersCount ?? 0) }
        case .recentlyActive:
            // Sort by Real Activity (Max Post Date), falling back to CreatedAt
            return list.sorted {
                let d1 = $0.lastActivityAt ?? $0.createdAt ?? Date.distantPast
                let d2 = $1.lastActivityAt ?? $1.createdAt ?? Date.distantPast
                return d1 > d2
            }
        case .alphabetical:
            return list.sorted { $0.name < $1.name }
        }
    }
    
    private let service = CommunityService.shared
    private let authService = AuthService.shared
    
    // Singleton Instance
    static let shared = CommunityViewModel()
    
    private init() {
        Task { await loadGroups() }
    }
    
    func loadGroups() async {
        isLoading = true
        errorMessage = nil
        print("🔄 loadGroups started - Current count: \(groups.count)")
        
        do {
            let allGroups = try await service.fetchAllGroups()
            print("📦 Fetched \(allGroups.count) groups from DB")
            
            let currentUserId = try await authService.currentUserID()
            let joinedIds = try await service.fetchJoinedGroupIDs(userId: currentUserId)
            print("🔗 User joined \(joinedIds.count) groups")
            
            // Map isJoined status, fetch member counts, and activity
            var groupsWithCounts: [CommunityGroup] = []
            for group in allGroups {
                var g = group
                g.isJoined = joinedIds.contains(g.id)
                
                // Fetch real member count and activity
                async let memberCount = try? service.fetchMemberCount(groupId: g.id)
                async let activityDate = try? service.fetchLastActivity(groupId: g.id)
                
                g.membersCount = await memberCount ?? 0
                g.lastActivityAt = await activityDate
                
                groupsWithCounts.append(g)
            }
            
            // MAIN THREAD UPDATE
            await MainActor.run {
                self.groups = groupsWithCounts
                
                // Debug counts
                let joinedCount = self.groups.filter { $0.isJoined == true }.count
                let discoverCount = self.groups.filter { $0.isJoined != true }.count
                print("✅ Updated vm.groups - Total: \(self.groups.count) (Joined: \(joinedCount), Discover: \(discoverCount), Active: \(self.groups.compactMap({$0.lastActivityAt}).count))")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error loading groups: \(error)")
        }
        isLoading = false
    }
    
    func refresh() async {
        await loadGroups()
    }
    
    private func performSearch() async {
        if searchText.isEmpty {
            await loadGroups()
            return
        }
        
        isLoading = true
        do {
            let results = try await service.searchGroups(query: searchText)
            let currentUserId = try await authService.currentUserID()
            let joinedIds = try await service.fetchJoinedGroupIDs(userId: currentUserId)
            
            self.groups = results.map { group in
                var g = group
                g.isJoined = joinedIds.contains(g.id)
                return g
            }
        } catch {
             print("Error searching groups: \(error)")
        }
        isLoading = false
    }
    
    func joinGroup(_ group: CommunityGroup) async {
        handleLocalJoin(groupId: group.id)
        
        do {
            let userId = try await authService.currentUserID()
            try await service.joinGroup(groupId: group.id, userId: userId)
        } catch {
            handleLocalLeave(groupId: group.id) // Revert (Leave is inverse of Join)
            errorMessage = "Failed to join group"
        }
    }
    
    func leaveGroup(_ group: CommunityGroup) async {
        handleLocalLeave(groupId: group.id)
        
        do {
            let userId = try await authService.currentUserID()
            try await service.leaveGroup(groupId: group.id, userId: userId)
        } catch {
            handleLocalJoin(groupId: group.id) // Revert (Join is inverse of Leave)
            errorMessage = "Failed to leave group"
        }
    }
    
    // MARK: - Local State Helpers (Public for other ViewModels)
    
    func handleLocalJoin(groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        var updatedGroup = groups[index]
        // Only update if not already joined to avoid double counting if called multiple times
        if updatedGroup.isJoined != true {
             updatedGroup.isJoined = true
             updatedGroup.membersCount = (updatedGroup.membersCount ?? 0) + 1
             groups[index] = updatedGroup
        }
    }
    
    func handleLocalLeave(groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        var updatedGroup = groups[index]
        // Only update if joined
        if updatedGroup.isJoined == true {
            updatedGroup.isJoined = false
            updatedGroup.membersCount = max(0, (updatedGroup.membersCount ?? 1) - 1)
            groups[index] = updatedGroup
        }
    }
    
    func createGroup(name: String, category: String, description: String) async {
        do {
            let userId = try await authService.currentUserID()
            print("🔵 Creating group with userId: \(userId)")
            
            // 1. Create on Backend
            var newGroup = try await service.createGroup(name: name, category: category, description: description, userId: userId)
            print("✅ Group created successfully on DB: \(newGroup.id)")
            
            // 2. Optimistic Local Update
            // The service already auto-joins the creator, so mark it as joined locally
            newGroup.isJoined = true
            newGroup.membersCount = 1 // Creator is the first member
            
            // 3. Update UI immediately
            await MainActor.run {
                // Prepend to top of list or add to list
                self.groups.insert(newGroup, at: 0)
                self.selectedGroup = newGroup // Optional: could auto-select or just show in list
                print("⚡️ Optimistically added new group to local list. New count: \(self.groups.count)")
            }
            
            // 4. Trigger full refresh in background just to be safe (syncs creator info etc)
            Task {
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s delay to allow DB propagation
                await loadGroups()
                print("🔄 Background refresh completed")
            }
            
        } catch {
            print("❌ Error creating group: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            errorMessage = "Failed to create group: \(error.localizedDescription)"
        }
    }
    
    func changeSortOption(_ option: CommunitySortOption) {
        sortOption = option
    }
}

enum CommunitySortOption: String, CaseIterable {
    case mostMembers = "Most Members"
    case recentlyActive = "Recently Active"
    case alphabetical = "Alphabetical"
}
