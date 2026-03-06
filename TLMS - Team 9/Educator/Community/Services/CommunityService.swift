

import Foundation
import Supabase

final class CommunityService {
    static let shared = CommunityService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Fetch Groups
    
    /// Fetches all groups properly ordered
    func fetchAllGroups() async throws -> [CommunityGroup] {
        let response: [CommunityGroup] = try await client
            .from("groups")
            .select()
            .order("created_at", ascending: false)
            .execute()
            .value
        
        // Fetch creator profiles
        let creatorIds = Set(response.compactMap { $0.createdBy })
        guard !creatorIds.isEmpty else { return response }
        
        struct ProfilePartial: Decodable {
            let id: UUID
            let first_name: String
            let last_name: String
            let avatar_url: String?
        }
        
        let profiles: [ProfilePartial] = try await client
            .from("learnerprofiles")
            .select("id, first_name, last_name, avatar_url")
            .in("id", values: Array(creatorIds))
            .execute()
            .value
            
        let profileMap = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        
        // Map names to groups
        return response.map { group in
            var g = group
            if let creatorId = g.createdBy, let profile = profileMap[creatorId] {
                g.creatorName = "\(profile.first_name) \(profile.last_name)"
                // Ideally CommunityGroup should have creatorAvatarUrl too, adding if sticking to existing model
            }
            return g
        }
    }

    // ... (skipping fetchMyCreatedGroups as it lacks creator join logic currently or assumes fetchAll does it) ...

    /// Search groups by name or category
    func searchGroups(query: String) async throws -> [CommunityGroup] {
        let response: [CommunityGroup] = try await client
            .from("groups")
            .select()
            .or("name.ilike.%\(query)%,category.ilike.%\(query)%")
            .execute()
            .value
            
        // Fetch creator profiles
        let creatorIds = Set(response.compactMap { $0.createdBy })
        guard !creatorIds.isEmpty else { return response }
        
        struct ProfilePartial: Decodable {
            let id: UUID
            let first_name: String
            let last_name: String
            let avatar_url: String?
        }
        
        let profiles: [ProfilePartial] = try await client
            .from("learnerprofiles")
            .select("id, first_name, last_name, avatar_url")
            .in("id", values: Array(creatorIds))
            .execute()
            .value
            
        let profileMap = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        
        return response.map { group in
            var g = group
            if let creatorId = g.createdBy, let profile = profileMap[creatorId] {
                g.creatorName = "\(profile.first_name) \(profile.last_name)"
            }
            return g
        }
    }
    
    // MARK: - Group Management
    
    func createGroup(name: String, category: String, description: String, userId: UUID) async throws -> CommunityGroup {
        struct NewGroup: Encodable {
            let name: String
            let category: String
            let description: String
            let created_by: UUID
        }
        
        let newGroup = NewGroup(name: name, category: category, description: description, created_by: userId)
        
        let response: [CommunityGroup] = try await client
            .from("groups")
            .insert(newGroup)
            .select()
            .execute()
            .value
        
        guard let group = response.first else {
            throw NSError(domain: "CommunityService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to create group"])
        }
        
        // Auto-join creator
        try await joinGroup(groupId: group.id, userId: userId)
        
        return group
    }
    
    func updateGroup(groupId: UUID, name: String, description: String, avatarUrl: String?) async throws {
        struct UpdateGroup: Encodable {
            let name: String
            let description: String
            let avatar_url: String?
        }
        
        let updateData = UpdateGroup(name: name, description: description, avatar_url: avatarUrl)
        
        try await client
            .from("groups")
            .update(updateData)
            .eq("id", value: groupId)
            .execute()
    }
    
    func deleteGroup(groupId: UUID) async throws {
        // Step 1: Delete all posts associated with the group
        // If comments are cascaded by DB on post delete, we are good.
        // If not, we'd need to fetch posts -> delete all comments -> delete posts.
        // Assuming posts -> comments cascade exists reference schema or best effort.
        try await client
            .from("posts")
            .delete()
            .eq("group_id", value: groupId)
            .execute()
        
        // Step 2: Delete all members (including self/admin)
        try await client
            .from("group_members")
            .delete()
            .eq("group_id", value: groupId)
            .execute()
        
        // Step 3: Delete the group itself
        try await client
            .from("groups")
            .delete()
            .eq("id", value: groupId)
            .execute()
    }
    
    // MARK: - Membership
    
    func joinGroup(groupId: UUID, userId: UUID) async throws {
        struct Member: Encodable {
            let group_id: UUID
            let user_id: UUID
            // joined_at is default now()
        }
        
        let member = Member(group_id: groupId, user_id: userId)
        
        try await client
            .from("group_members")
            .insert(member)
            .execute()
    }
    
    func leaveGroup(groupId: UUID, userId: UUID) async throws {
        try await client
            .from("group_members")
            .delete()
            .eq("group_id", value: groupId)
            .eq("user_id", value: userId)
            .execute()
    }
    
    func removeMember(groupId: UUID, userId: UUID) async throws {
        // Same as leaveGroup but semantically distinct for Admin action
        try await leaveGroup(groupId: groupId, userId: userId)
    }
    
    func fetchJoinedGroupIDs(userId: UUID) async throws -> [UUID] {
        struct MemberResponse: Decodable {
            let group_id: UUID
        }
        
        let response: [MemberResponse] = try await client
            .from("group_members")
            .select("group_id")
            .eq("user_id", value: userId)
            .execute()
            .value
            
        return response.map { $0.group_id }
    }
    
    func fetchMyCreatedGroups(userId: UUID) async throws -> [CommunityGroup] {
        let response: [CommunityGroup] = try await client
            .from("groups")
            .select()
            .eq("created_by", value: userId)
            .execute()
            .value
        return response
    }

    // MARK: - Member Management Helpers
    
    func fetchGroupMembers(groupId: UUID) async throws -> [CommunityMemberProfile] {
        // Step 1: Get Member User IDs and Join Dates
        struct MemberData: Decodable {
            let user_id: UUID
            let joined_at: Date
        }
        
        let members: [MemberData] = try await client
            .from("group_members")
            .select("user_id, joined_at")
            .eq("group_id", value: groupId)
            .execute()
            .value
            
        guard !members.isEmpty else { return [] }
        
        let memberMap = Dictionary(uniqueKeysWithValues: members.map { ($0.user_id, $0) })
        let userIDs = members.map { $0.user_id }
        
        // Step 2: Fetch Profiles with Activity Status
        struct Profile: Decodable {
            let id: UUID
            let first_name: String
            let last_name: String?
            let avatar_url: String?
            let is_active: Bool?
        }
        
        let profiles: [Profile] = try await client
            .from("learnerprofiles")
            .select("id, first_name, last_name, avatar_url, is_active")
            .in("id", values: userIDs)
            .execute()
            .value
            
        // Map to UI Model
        return profiles.map { profile in
            let joinDate = memberMap[profile.id]?.joined_at ?? Date()
            
            return CommunityMemberProfile(
                id: profile.id,
                name: "\(profile.first_name) \(profile.last_name)",
                avatarUrl: profile.avatar_url,
                isActive: profile.is_active ?? false,
                lastSeen: nil, // DB Schema might not have last_seen yet
                joinedAt: joinDate
            )
        }
    }
    
    func fetchMemberCount(groupId: UUID) async throws -> Int {
        let count = try await client
            .from("group_members")
            .select("id", head: true, count: .exact)
            .eq("group_id", value: groupId)
            .execute()
            .count
        
        return count ?? 0
    }
    
    func fetchLastActivity(groupId: UUID) async throws -> Date? {
        struct PostDate: Decodable {
            let created_at: Date
        }
        
        let response: [PostDate] = try await client
            .from("posts")
            .select("created_at")
            .eq("group_id", value: groupId)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value
            
        return response.first?.created_at
    }
}

// Simple struct for passing member info
struct CommunityMemberProfile: Identifiable {
    let id: UUID
    let name: String
    let avatarUrl: String?
    let isActive: Bool
    let lastSeen: Date?
    let joinedAt: Date
}

