

import SwiftUI
import Combine

struct CourseCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let course: CourseModel
    let modulesAndLessons: String
    let learnerCount: Int
    var onDelete: () -> Void
    var onArchive: () -> Void
    var onActivate: () -> Void
    
    var body: some View {
        HStack(spacing: 18) {
            // Thumbnail
            thumbnailView
            
            VStack(alignment: .leading, spacing: 8) {
                // Title and Menu
                HStack(alignment: .top) {
                    Text(course.title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Spacer()
                    
                    Menu {
                        let status = course.status.lowercased()
                        
                        if status == "archived" {
                            Button(action: onActivate) {
                                Label("Make Live", systemImage: "play.circle")
                            }
                        } else if status == "suspended" {
                            Button(action: onActivate) {
                                Label("Unsuspend", systemImage: "play.circle")
                            }
                            Button(action: onArchive) {
                                Label("Archive", systemImage: "archivebox")
                            }
                        } else if status == "unsuspend_requested" {
                            Button(action: onArchive) {
                                Label("Archive", systemImage: "archivebox")
                            }
                        } else {
                            // Default for Active, Draft, Pending
                            Button(action: onArchive) {
                                Label("Archive Course", systemImage: "archivebox")
                            }
                        }
                        
                        Button(role: .destructive, action: onDelete) {
                            Label("Delete Course", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 14))
                            .foregroundColor(themeManager.colors.textSecondary)
                            .padding(8)
                            .background(themeManager.colors.textPrimary.opacity(0.05))
                            .clipShape(Circle())
                    }
                }
                
                Text(modulesAndLessons)
                    .font(.caption.weight(.medium))
                    .foregroundColor(themeManager.colors.textSecondary)

                // Metadata (Date & Department)
                VStack(alignment: .leading, spacing: 4) {
                    Text(formatDate(course.created_at) ?? "")
                        .font(.caption2)
                        .foregroundColor(themeManager.colors.textMuted)
                    
                    Text(course.category)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(themeManager.colors.accentBlue.opacity(0.8))
                }
                
                Spacer()
                
                // Footer: Learners & Status
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "person.2.fill")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.accentBlue)
                        Text("\(learnerCount) Learners")
                            .font(.caption.weight(.medium))
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                    
                    Spacer()
                    
                    statusBadge
                }
            }
        }
        .padding(18)
        .background(themeManager.colors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: themeManager.colors.textPrimary.opacity(0.1), radius: 10, x: 0, y: 5)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    private var thumbnailView: some View {
        Group {
            if let _ = course.thumbnail_url {
                // Placeholder for actual image loading
                Circle()
                    .fill(themeManager.colors.textPrimary.opacity(0.1))
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(themeManager.colors.textSecondary)
                    )
            } else {
                ZStack {
                    Circle()
                        .fill(GradientGenerator.gradientForCourse(course.id))
                    
                    Text(String(course.title.prefix(1)))
                        .font(.title2)
                        .bold()
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: 72, height: 72)
    }
    
    private var statusBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)
            
            Text(displayStatus)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(statusColor)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(statusColor.opacity(0.12))
        .clipShape(Capsule())
    }
    
    private var displayStatus: String {
        let status = course.status.lowercased()
        if status == "unsuspend_requested" {
            return "AWAITING UNSUSPEND"
        }
        return status.uppercased()
    }
    
    private var statusColor: Color {
        switch course.status.lowercased() {
        case "active", "published": return themeManager.colors.statusSuccess
        case "pending", "pending review", "unsuspend_requested": return themeManager.colors.statusWarning
        case "draft": return themeManager.colors.accentBlue
        case "suspended": return themeManager.colors.statusDanger
        case "archived": return themeManager.colors.textMuted
        default: return .gray
        }
    }
    
    private func formatDate(_ date: Date?) -> String? {
        guard let date = date else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return "Created " + formatter.string(from: date)
    }
}
