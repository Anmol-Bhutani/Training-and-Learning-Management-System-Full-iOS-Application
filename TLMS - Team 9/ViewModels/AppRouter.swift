

import SwiftUI
import Combine

@MainActor
final class RoleRouter: ObservableObject {

    // MARK: - Singleton
    static let shared = RoleRouter()

    // MARK: - Published State
    @Published private(set) var role: UserRole? = nil
    @Published private(set) var isAuthenticated: Bool = false

    // MARK: - Init
    private init() {
        print("🧭 RoleRouter initialized")
    }

    // MARK: - Configure After Login
    func configure(role: UserRole, isAuthenticated: Bool) {
        print("🧭 RoleRouter.configure()")
        print("   🔐 isAuthenticated:", isAuthenticated)
        print("   👤 role:", role.rawValue)

        self.role = role
        self.isAuthenticated = isAuthenticated
    }

    // MARK: - Reset On Logout
    func reset() {
        print("🔴 RoleRouter.reset() → Clearing session")

        role = nil
        isAuthenticated = false
    }
}
