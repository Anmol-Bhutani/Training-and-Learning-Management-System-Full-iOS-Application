

import Foundation

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case admin
    case educator
    case learner

    var id: String { rawValue }
}
