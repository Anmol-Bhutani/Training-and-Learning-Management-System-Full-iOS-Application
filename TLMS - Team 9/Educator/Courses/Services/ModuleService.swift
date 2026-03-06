
import Foundation
import Supabase

final class ModuleService {
    static let shared = ModuleService()
    private let client = SupabaseService.shared.client
    
    private init() {}
    
    // MARK: - Fetch Modules
    
    func fetchModules(courseId: UUID) async throws -> [ModuleModel] {
        print("🔍 ModuleService: Fetching modules for courseId: \(courseId)")
        let response: [ModuleModel] = try await client
            .from("course_modules")
            .select()
            .eq("course_id", value: courseId)
            .order("order_index", ascending: true)
            .execute()
            .value
        
        print("✅ ModuleService: Fetched \(response.count) modules")
        return response
    }
    
    // MARK: - Create Module
    
    func createModule(_ module: ModuleModel) async throws -> ModuleModel {
        struct ModuleInsertPayload: Encodable {
            let id: UUID
            let course_id: UUID
            let title: String
            let description: String // DB column is 'description', not 'objective'
            let order_index: Int
            // 'status' does not exist in the provided schema for course_modules
            let created_at: Date?
        }
        
        let payload = ModuleInsertPayload(
            id: module.id,
            course_id: module.courseId,
            title: module.title,
            description: module.objective, // Mapping objective -> description
            order_index: module.orderIndex,
            created_at: module.createdAt
        )
        
        let response: [ModuleModel] = try await client
            .from("course_modules")
            .insert(payload)
            .select()
            .execute()
            .value
            
        guard let createdModule = response.first else {
            throw NSError(domain: "ModuleService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to create module"])
        }
        
        return createdModule
    }
    
    // MARK: - Update Module
    
    func updateModule(_ module: ModuleModel) async throws {
        try await client
            .from("course_modules")
            .update(module)
            .eq("id", value: module.id)
            .execute()
    }
    
    // MARK: - Delete Module
    
    func deleteModule(id: UUID) async throws {
        try await client
            .from("course_modules")
            .delete()
            .eq("id", value: id)
            .execute()
    }
    
    // MARK: - Reorder Modules
    
    func updateModuleOrder(updates: [(id: UUID, index: Int)]) async throws {
        // This usually requires a bulk update or multiple calls.
        // For simplicity, we'll do multiple calls for now, but in production, an RPC or bulk UPSERT is better.
        for update in updates {
            try await client
                .from("course_modules")
                .update(["order_index": update.index])
                .eq("id", value: update.id)
                .execute()
        }
    }
}
