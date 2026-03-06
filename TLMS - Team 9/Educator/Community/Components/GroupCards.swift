

import SwiftUI

// MARK: - Joined Group Card (Horizontal Scroll)
struct JoinedGroupCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let group: CommunityGroup
    let action: () -> Void

    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                // Group Avatar
                ZStack(alignment: .bottomTrailing) {
                    if let urlString = group.avatarUrl, let url = URL(string: urlString) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            themeManager.colors.textMuted.opacity(0.3)
                        }
                        .frame(width: 100, height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        // Fallback
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [themeManager.colors.accentBlue, themeManager.colors.accentPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 100, height: 100)
                            .overlay {
                                Image(systemName: "person.2.circle.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.white)
                            }
                    }
                }
                
                VStack(spacing: 4) {
                    Text(group.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineLimit(1)
                    
                    Text("\(formatCount(group.membersCount ?? 0)) members")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                // Activity Indicator (Mocked for now as 'Active now')
                HStack(spacing: 4) {
                    Circle()
                        .fill(themeManager.colors.statusSuccess)
                        .frame(width: 6, height: 6)
                    
                    Text("Active now")
                        .font(.caption2)
                        .foregroundColor(themeManager.colors.statusSuccess)
                }
            }
            .frame(width: 140)
            .padding(.vertical, 16)
            .padding(.horizontal, 12)
            .background(themeManager.colors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
    
    private func formatCount(_ count: Int) -> String {
        if count >= 1000 {
            return String(format: "%.1fk", Double(count) / 1000.0)
        }
        return "\(count)"
    }
}

// MARK: - Discover Group Card (Vertical List)
struct DiscoverGroupCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let group: CommunityGroup
    // For join action we pass a closure
    let onJoin: () -> Void
    @State private var isJoining = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                // Group Icon
                if let urlString = group.avatarUrl, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        themeManager.colors.textMuted.opacity(0.3)
                    }
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: [themeManager.colors.accentBlue.opacity(0.6), themeManager.colors.accentPurple.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 56, height: 56)
                        .overlay {
                            Image(systemName: "person.2.circle")
                                .font(.title2)
                                .foregroundColor(.white)
                        }
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(group.name)
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(group.category ?? "General")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    Text(group.description ?? "")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .lineLimit(2)
                }
                
                Spacer()
            }
            
            // Bottom Stats & Action
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "person.2")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                    Text("\(group.membersCount ?? 0)")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                Button {
                    isJoining = true
                    onJoin()
                    // Revert state if needed or let parent updates handle it (parent refresh will remove it from discover list)
                } label: {
                    if isJoining {
                        ProgressView().scaleEffect(0.8)
                            .tint(themeManager.colors.textPrimary)
                    } else {
                        Text("Join")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(themeManager.colors.accentBlue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(14)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}
