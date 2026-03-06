

import SwiftUI

struct PostCardView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var post: Post
    let onLike: () -> Void
    let onShare: () -> Void 
    var onDelete: (() -> Void)? = nil // Default nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Author Header
            HStack(spacing: 12) {
                // ... Avatar logic (omitted, stays same) ...
                if let urlString = post.authorAvatarUrl, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                         image.resizable().scaledToFill()
                    } placeholder: {
                        themeManager.colors.textMuted.opacity(0.3)
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .font(.title2)
                        .foregroundColor(themeManager.colors.accentBlue)
                        .frame(width: 44, height: 44)
                        .background(themeManager.colors.inputBackground)
                        .clipShape(Circle())
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.authorName ?? "Unknown User")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(post.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                if let onDelete = onDelete {
                    Menu {
                        Button(role: .destructive, action: onDelete) {
                            Label("Delete Post", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundColor(themeManager.colors.textSecondary)
                            .font(.subheadline)
                            .frame(width: 30, height: 30) // Enlarge hit area
                    }
                }
            }
            
            // Post Content
            // Wrap in NavigationLink for clickability
            NavigationLink(destination: CommentsScreen(post: $post).environmentObject(themeManager)) {
                Text(post.content)
                    .font(.body)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineSpacing(2)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(PlainButtonStyle())
            
            // Attachment View
            if let attachment = post.attachmentUrl {
                if let url = URL(string: attachment), UIApplication.shared.canOpenURL(url) {
                    // Real URL -> Link
                    Link(destination: url) {
                        AttachmentCard(filename: attachment, isDownload: true)
                    }
                } else {
                    // Mock/Text Attachment
                    AttachmentCard(filename: attachment, isDownload: false)
                }
            }
            
            Divider().overlay(themeManager.colors.borderColor)
            
            // Action Bar
            HStack(spacing: 20) {
                Button(action: onLike) {
                    HStack(spacing: 4) {
                        Image(systemName: (post.isLikedByCurrentUser ?? false) ? "hand.thumbsup.fill" : "hand.thumbsup")
                            .font(.subheadline)
                            .foregroundColor((post.isLikedByCurrentUser ?? false) ? themeManager.colors.accentBlue : themeManager.colors.textSecondary)
                        
                        if post.likesCount > 0 {
                            Text("\(post.likesCount)")
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                
                // Comments Indicator - Clickable
                NavigationLink(destination: CommentsScreen(post: $post).environmentObject(themeManager)) {
                    HStack(spacing: 4) {
                        Image(systemName: "bubble.left")
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                        
                        Text("\(post.commentsCount)")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .buttonStyle(PlainButtonStyle())
                
                Spacer()
                
                // Share Button
                ShareLink(item: post.content) {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

struct AttachmentCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let filename: String
    let isDownload: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "doc.fill")
                    .foregroundColor(.blue)
                    .font(.title3)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(filename)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1)
                
                Text("Attachment")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            if isDownload {
                Image(systemName: "arrow.down.circle")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
        }
        .padding(12)
        .background(themeManager.colors.inputBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor, lineWidth: 0.5)
        )
    }
}
