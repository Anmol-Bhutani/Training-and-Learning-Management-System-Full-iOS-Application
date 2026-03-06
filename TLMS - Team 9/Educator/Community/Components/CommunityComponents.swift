import SwiftUI

// MARK: - Filter Chip
struct FilterChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                action()
            }
        }) {
            Text(title)
                .font(.system(size: 13, weight: selected ? .semibold : .medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    selected 
                    ? AppColors.accentBlue
                    : AppColors.cardBackground
                )
                .foregroundColor(selected ? .white : AppColors.textSecondary)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(selected ? Color.clear : AppColors.borderColor, lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
        .animation(.easeInOut(duration: 0.2), value: selected)
    }
}

// MARK: - Joined Row (Group card for joined groups)
struct JoinedRow: View {
    let group: CommunityGroup
    let lastMessage: String?
    let lastMessageTime: String?
    let isActive: Bool
    
    init(group: CommunityGroup, lastMessage: String? = nil, lastMessageTime: String? = nil, isActive: Bool = false) {
        self.group = group
        self.lastMessage = lastMessage
        self.lastMessageTime = lastMessageTime
        self.isActive = isActive
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon with activity indicator
            ZStack(alignment: .topTrailing) {
                groupIcon
                
                if isActive {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 10, height: 10)
                        .offset(x: 4, y: -4)
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(group.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if let time = lastMessageTime {
                        Text(time)
                            .font(.caption2)
                            .foregroundColor(AppColors.textMuted)
                    }
                }
                
                if let message = lastMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                } else if let desc = group.description {
                    Text(desc)
                        .font(.subheadline)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                }
            }
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textMuted)
        }
        .padding(16)
        .background(AppColors.cardBackground)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppColors.borderColor, lineWidth: 1)
        )
    }
    
    private var groupIcon: some View {
        Group {
            if let urlString = group.avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    iconPlaceholder
                }
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                iconPlaceholder
            }
        }
    }
    
    private var iconPlaceholder: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(categoryColor.opacity(0.2))
            .frame(width: 50, height: 50)
            .overlay(
                Text(String(group.name.prefix(1)).uppercased())
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(categoryColor)
            )
    }
    
    private var categoryColor: Color {
        switch (group.category ?? "").lowercased() {
        case "technology": return .blue
        case "science": return .cyan
        case "arts": return .purple
        case "education": return .green
        case "sports": return .orange
        default: return AppColors.accentBlue
        }
    }
}

// MARK: - Discover Card (Horizontal scrolling card)
struct DiscoverCard: View {
    let group: CommunityGroup
    let onJoin: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            // Icon
            groupIcon
            
            // Title
            Text(group.name)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .lineLimit(1)
            
            // Members count
            Text("\(group.membersCount ?? 0) members")
                .font(.caption)
                .foregroundColor(AppColors.textSecondary)
            
            // Active indicator
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                Text("Active now")
                    .font(.caption)
                    .foregroundColor(.green)
            }
            
            // Join button
            Button(action: onJoin) {
                Text("Join")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(AppColors.accentBlue)
                    .cornerRadius(8)
            }
        }
        .frame(width: 160)
        .padding(16)
        .background(AppColors.cardBackground)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(AppColors.borderColor, lineWidth: 1)
        )
    }
    
    private var groupIcon: some View {
        Group {
            if let urlString = group.avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    iconPlaceholder
                }
                .frame(width: 70, height: 70)
                .clipShape(RoundedRectangle(cornerRadius: 20))
            } else {
                iconPlaceholder
            }
        }
    }
    
    private var iconPlaceholder: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(
                LinearGradient(
                    colors: [categoryColor, categoryColor.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 70, height: 70)
            .overlay(
                Text(String(group.name.prefix(1)).uppercased())
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
            )
    }
    
    private var categoryColor: Color {
        switch (group.category ?? "").lowercased() {
        case "technology": return .blue
        case "science": return .cyan
        case "arts": return .purple
        case "education": return .green
        case "sports": return .orange
        default: return AppColors.accentBlue
        }
    }
}

// MARK: - Chat Bubble (Activity feed message)
struct ChatBubble: View {
    let name: String
    let message: String
    let time: String
    let avatarUrl: String?
    let color: Color
    
    init(name: String, message: String, time: String, avatarUrl: String? = nil, color: Color = .blue) {
        self.name = name
        self.message = message
        self.time = time
        self.avatarUrl = avatarUrl
        self.color = color
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Avatar
            avatar
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.textPrimary)
                    
                    Spacer()
                    
                    Text(time)
                        .font(.caption)
                        .foregroundColor(AppColors.textMuted)
                }
                
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
            }
        }
        .padding(14)
        .background(AppColors.cardBackground.opacity(0.5))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.borderColor, lineWidth: 1)
        )
    }
    
    private var avatar: some View {
        Group {
            if let urlString = avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    avatarPlaceholder
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())
            } else {
                avatarPlaceholder
            }
        }
    }
    
    private var avatarPlaceholder: some View {
        Circle()
            .fill(color)
            .frame(width: 40, height: 40)
            .overlay(
                Text(String(name.prefix(1)).uppercased())
                    .font(.headline)
                    .foregroundColor(.white)
            )
    }
}

// MARK: - Section Header
struct CommunitySectionHeader: View {
    let title: String
    let count: Int?
    let actionTitle: String?
    let action: (() -> Void)?
    
    init(title: String, count: Int? = nil, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.count = count
        self.actionTitle = actionTitle
        self.action = action
    }
    
    var body: some View {
        HStack {
            Text(title)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(AppColors.textPrimary)
            
            if let count = count {
                Text("\(count)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppColors.cardBackground)
                    .clipShape(Capsule())
            }
            
            Spacer()
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.accentBlue)
                }
            }
        }
    }
}
