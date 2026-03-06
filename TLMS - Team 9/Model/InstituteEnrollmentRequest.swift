

import Foundation

// MARK: - Institute Enrollment Request Model
struct InstituteEnrollmentRequest: Identifiable, Codable {
    let id: UUID
    let user_id: UUID
    let course_id: UUID
    let institute_code: String?
    var status: String
    let requested_at: Date?
    var reviewed_at: Date?
    var reviewed_by: UUID?
    let notes: String?
    
    // Joined data (optional, populated when fetching with joins)
    var learner_name: String?
    var course_title: String?
    
    var statusEnum: InstituteRequestStatus {
        InstituteRequestStatus(rawValue: status.lowercased()) ?? .pending
    }
}

// MARK: - Institute Request Status Enum
enum InstituteRequestStatus: String, CaseIterable, Codable {
    case pending = "pending"
    case approved = "approved"
    case rejected = "rejected"
    
    var displayName: String {
        switch self {
        case .pending: return "Pending Approval"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        }
    }
}
