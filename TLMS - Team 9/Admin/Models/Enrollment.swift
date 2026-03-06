import Foundation
import SwiftUI

// MARK: - Enrollment Model
struct Enrollment: Identifiable {
    let id: UUID
    let learnerId: UUID
    let courseId: UUID
    let learnerName: String
    let courseName: String
    var status: EnrollmentStatus
}

// MARK: - Enrollment Status Enum
enum EnrollmentStatus: String, CaseIterable, Codable {
    case active = "Active"
    case pending = "Pending"
    case suspended = "Suspended"
    case approved = "Approved"
    case rejected = "Rejected"
    case removed = "Removed" // Helper status for filtering out deleted items locally
}
