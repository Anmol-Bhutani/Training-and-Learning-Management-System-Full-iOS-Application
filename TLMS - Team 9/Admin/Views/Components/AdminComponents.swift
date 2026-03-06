import SwiftUI
import Supabase
import Combine

// MARK: - Stat Card Component
struct StatCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.title3)
                Spacer()
            }
            Text(value)
                .font(.system(.title, design: .rounded).weight(.bold))
                .foregroundColor(themeManager.colors.textPrimary)
            Text(title)
                .font(.system(.caption, design: .rounded))
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - Action Item Component  
struct ActionItem: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 48, height: 48)
                .background(color.opacity(0.12))
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.headline, design: .rounded))
                    .foregroundColor(themeManager.colors.textPrimary)
                Text(subtitle)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(themeManager.colors.textMuted)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// MARK: - User Row Component
struct UserRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let name: String
    let role: String
    let isActive: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 40))
                .foregroundColor(themeManager.colors.textSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(.headline, design: .rounded))
                    .foregroundColor(themeManager.colors.textPrimary)
                Text(role.capitalized)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            Spacer()
            Circle()
                .fill(isActive ? themeManager.colors.statusSuccess : themeManager.colors.statusWarning)
                .frame(width: 8, height: 8)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Course Row Component
struct CourseRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let course: AdminCourseModel
    let color: Color
    let showApprovalControls: Bool
    let onView: () -> Void
    let onApprove: () -> Void
    let onReject: () -> Void
    let onArchive: () -> Void
    let onSuspend: () -> Void
    var archiveLabel: String = "Archive"
    var archiveIcon: String = "archivebox"
    var archiveColor: Color? // Optional to override
    var suspendLabel: String = "Suspend"
    var suspendIcon: String = "pause.circle"
    var suspendColor: Color? // Optional to override
    var approveLabel: String = "Approve"
    
    private var resolvedArchiveColor: Color {
        archiveColor ?? themeManager.colors.textSecondary
    }
    
    private var resolvedSuspendColor: Color {
        suspendColor ?? themeManager.colors.statusWarning
    }
    
    private var statusIcon: String {
        switch course.status.lowercased() {
        case "active": return "checkmark"
        case "pending": return "clock"
        case "archived": return "xmark"
        case "rejected": return "xmark"
        case "suspended": return "pause"
        default: return "clock"
        }
    }
    
    private var iconBackgroundColor: Color {
        switch course.status.lowercased() {
        case "active": return themeManager.colors.statusSuccess
        case "pending": return themeManager.colors.statusWarning
        case "unsuspend_requested": return themeManager.colors.statusWarning
        case "archived": return themeManager.colors.textMuted
        case "rejected": return themeManager.colors.statusDanger
        case "suspended": return themeManager.colors.statusWarning
        default: return themeManager.colors.statusWarning
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Main Card Content
            HStack(spacing: 16) {
                // Status Icon
                ZStack {
                    Circle()
                        .fill(iconBackgroundColor.opacity(0.2))
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: statusIcon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(iconBackgroundColor)
                }
                
                // Course Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(course.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(formatDate(course.createdAt))
                            .font(.system(size: 11))
                            .foregroundColor(themeManager.colors.textMuted)
                        
                        Text("\(course.category) • \(course.level) • \(course.learnerCount) Learners")
                            .font(.system(size: 13))
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                
                Spacer()
                
                // Status Badge
                Text(displayStatus)
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(color)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .padding(.top, 16)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            
            // Divider
            Rectangle()
                .fill(themeManager.colors.borderColor.opacity(0.3))
                .frame(height: 1)
                .padding(.horizontal, 16)
            
            // Action Buttons
            HStack(spacing: 0) {
                // View Button
                Button(action: onView) {
                    HStack(spacing: 6) {
                        Image(systemName: "eye")
                            .font(.system(size: 14))
                        Text("View")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundColor(themeManager.colors.accentBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                
                Rectangle()
                    .fill(themeManager.colors.borderColor.opacity(0.3))
                    .frame(width: 1)
                
                if showApprovalControls {
                    // Approve Button
                    Button(action: onApprove) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: 14))
                            Text(approveLabel)
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(themeManager.colors.statusSuccess)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    
                    Rectangle()
                        .fill(themeManager.colors.borderColor.opacity(0.3))
                        .frame(width: 1)
                    
                    // Reject Button
                    Button(action: onReject) {
                        HStack(spacing: 6) {
                            Image(systemName: "xmark.circle")
                                .font(.system(size: 14))
                            Text("Reject")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(themeManager.colors.statusDanger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                } else {
                    // Archive Button
                    Button(action: onArchive) {
                        HStack(spacing: 6) {
                            Image(systemName: archiveIcon)
                                .font(.system(size: 14))
                            Text(archiveLabel)
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(resolvedArchiveColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    
                    Rectangle()
                        .fill(themeManager.colors.borderColor.opacity(0.3))
                        .frame(width: 1)
                    
                    // Suspend Button
                    Button(action: onSuspend) {
                        HStack(spacing: 6) {
                            Image(systemName: suspendIcon)
                                .font(.system(size: 14))
                            Text(suspendLabel)
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(resolvedSuspendColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .shadow(color: themeManager.colors.textPrimary.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    private var displayStatus: String {
        let status = course.status.lowercased()
        if status == "unsuspend_requested" {
            return "AWAITING UNSUSPEND"
        }
        return status.capitalized
    }
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        if let date = formatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "MMM d, yyyy"
            return displayFormatter.string(from: date)
        }
        
        // Fallback for simple date strings
        let simpleFormatter = DateFormatter()
        simpleFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = simpleFormatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "MMM d, yyyy"
            return displayFormatter.string(from: date)
        }
        
        return dateString
    }
}

// MARK: - Notification Row Component
struct NotificationRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let message: String
    let time: String
    let icon: String
    let color: Color
    let isUnread: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .foregroundColor(color)
            }
            
            // Text Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    Spacer()
                    Text(time)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundColor(themeManager.colors.textMuted)
                }
                
                Text(message)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineLimit(2)
            }
            
            // Unread Dot
            if isUnread {
                Circle()
                    .fill(themeManager.colors.accentBlue)
                    .frame(width: 8, height: 8)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Admin Notification Card
struct AdminNotificationCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let notification: AdminNotificationModel
    let markAsRead: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                // Icon Container
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(notification.color.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: notification.icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(notification.color)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(notification.title)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(themeManager.colors.textPrimary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(notification.time)
                            .font(.system(.caption2, design: .rounded))
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                    
                    Text(notification.message)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(themeManager.colors.textSecondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            if notification.isUnread {
                HStack {
                    Spacer()
                    Button(action: markAsRead) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Mark as Read")
                        }
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(themeManager.colors.accentBlue.opacity(0.1))
                        .cornerRadius(20)
                    }
                }
            }
        }
        .padding(16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(notification.isUnread ? themeManager.colors.accentBlue.opacity(0.3) : themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

/// Empty State View for lists
struct EmptyStateView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let icon: String
    let title: String
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(themeManager.colors.accentBlue.opacity(0.3))
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text(message)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Detail Row Component
struct DetailRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    var icon: String
    var label: String
    var value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(themeManager.colors.textSecondary)
                .frame(width: 24)
            Text(label)
                .foregroundColor(themeManager.colors.textSecondary)
            Spacer()
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundColor(themeManager.colors.textPrimary)
        }
        .padding(.vertical, 4)
    }
}
