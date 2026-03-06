import Foundation
import SwiftUI

enum NotificationType: String, Codable {
    case enrollment = "enrollment"
    case courseApproval = "course_submission"
    case systemMaintenance = "system_maintenance"
    case courseUpdate = "course_update"
    case general = "general"
}

struct AdminNotificationModel: Identifiable, Codable {
    let id: UUID
    let title: String
    let message: String
    let created_at: String // DB uses this name
    let type: NotificationType
    let reference_id: UUID?
    var is_read: Bool
    let user_id: UUID? // NULL for admins
    
    // Computed properties for UI compatibility
    var time: String {
        return timeAgo(from: created_at)
    }
    
    var rawDate: Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: created_at) ?? Date()
    }
    
    var icon: String {
        switch type {
        case .enrollment: return "person.crop.circle.badge.questionmark"
        case .courseApproval: return "exclamationmark.triangle.fill"
        case .systemMaintenance: return "gearshape.fill"
        case .courseUpdate: return "doc.text.fill"
        case .general: return "bell.fill"
        }
    }
    
    var color: Color {
        switch type {
        case .enrollment: return .blue
        case .courseApproval: return .orange
        case .systemMaintenance: return .red
        case .courseUpdate: return .purple
        case .general: return .gray
        }
    }
    
    var isUnread: Bool { is_read == false }

    private func timeAgo(from dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: dateString) else { return "Just now" }
        let relativeFormatter = RelativeDateTimeFormatter()
        relativeFormatter.unitsStyle = .abbreviated
        return relativeFormatter.localizedString(for: date, relativeTo: Date())
    }
}
