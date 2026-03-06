

import Foundation

struct EducatorProfileData {
    let user: EducatorUser
    let stats: EducatorStats
    let bio: String
    let appInfo: EducatorAppInfo
}

struct EducatorUser {
    let id: UUID
    let name: String
    let email: String
    let department: String?
    let avatarUrl: String
}

struct EducatorStats {
    let courses: Int
    let learners: Int
    let rating: Double
}

struct EducatorAppInfo {
    let version: String
    let build: String
}
