//
//  CommentsScreen.swift
//  TLMS - Team 9
//
//  Created by Automation on 14/01/26.
//

import SwiftUI

struct CommentsScreen: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject var viewModel: PostViewModel
    @Binding var post: Post
    
    // UI State from PostDiscussionView
    @State private var newComment = ""
    @State private var replyingTo: Comment?
    // showOverflowMenu removed
    @State private var likeAnimationScale: CGFloat = 1.0
    @FocusState private var isCommentFieldFocused: Bool
    @Namespace private var animationNamespace
    
    init(post: Binding<Post>) {
        _post = post
        _viewModel = StateObject(wrappedValue: PostViewModel(post: post.wrappedValue))
    }
    
    var body: some View {
        ZStack {
            // Use dashboard background or system background
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        // MARK: - Post Header
                        postHeaderSection
                        
                        Divider()
                            .overlay(themeManager.colors.borderColor)
                            .padding(.vertical, 16)
                        
                        // MARK: - Action Buttons
                        postActionsSection
                        
                        Divider()
                            .overlay(themeManager.colors.borderColor)
                            .padding(.vertical, 16)
                        
                        // MARK: - Comments Section
                        // Use viewModel.comments instead of post.commentsList
                        if viewModel.comments.isEmpty && !viewModel.isLoadingComments {
                            emptyCommentsState
                        } else {
                            if viewModel.isLoadingComments {
                                ProgressView()
                                    .tint(themeManager.colors.textPrimary)
                                    .padding()
                            }
                            commentsListSection
                        }
                    }
                    .padding(.horizontal, 16)
                }
                
                // MARK: - Comment Input Bar
                commentInputBar
            }
        }
        .navigationTitle("Discussion")
        .navigationBarTitleDisplayMode(.inline)
        // Toolbar removed as "Share Post" was the only option and is now removed.
        .preferredColorScheme(.dark)
        .onChange(of: viewModel.post) { newValue in
             post = newValue
        }
    }
    
    // MARK: - Post Header Section
    private var postHeaderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Author Info
            HStack(spacing: 12) {
                if let urlString = viewModel.post.authorAvatarUrl, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        themeManager.colors.textMuted.opacity(0.3)
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                } else {
                    Image(systemName: "person.circle.fill")
                        .font(.title2)
                        .foregroundColor(themeManager.colors.accentBlue)
                        .frame(width: 44, height: 44)
                        .background(themeManager.colors.inputBackground)
                        .clipShape(Circle())
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.post.author)
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(viewModel.post.timestamp)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
            }
            
            // Post Content
            Text(viewModel.post.content)
                .font(.body)
                .foregroundColor(themeManager.colors.textPrimary)
                .lineSpacing(4)
            
            // Attachment Preview
            if let attachment = viewModel.post.attachment {
                attachmentView(attachment)
            }
        }
        .padding(.top, 12)
    }
    
    // MARK: - Attachment View
    private func attachmentView(_ attachment: String) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(themeManager.colors.cardBackground)
                .frame(width: 56, height: 56)
                .overlay {
                    Image(systemName: "doc.fill")
                        .font(.title2)
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(attachment) // Showing URL or name
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1)
                
                Text("Attachment")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "arrow.down.circle")
                .font(.title3)
                .foregroundColor(themeManager.colors.accentBlue)
        }
        .padding(12)
        .background(themeManager.colors.inputBackground)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
        .padding(.top, 8)
    }
    
    // MARK: - Post Actions Section
    private var postActionsSection: some View {
        HStack(spacing: 0) {
            // Like Button
            Button {
                performLikeAnimation()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: viewModel.post.didLike ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundColor(viewModel.post.didLike ? themeManager.colors.statusDanger : themeManager.colors.textPrimary)
                        .scaleEffect(likeAnimationScale)
                    
                    if viewModel.post.likes > 0 {
                        Text("\(viewModel.post.likes)")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .frame(height: 44)
            }
            
            Spacer()
            
            // Comment Button
            Button {
                isCommentFieldFocused = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bubble.left")
                        .font(.title3)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    if viewModel.post.comments > 0 {
                        Text("\(viewModel.post.comments)")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .frame(height: 44)
            }
            
            Spacer() // Keep one spacer to push items to the left/center as appropriate, or remove if we want them grouped left. 
            // Looking at the original: Like - Spacer - Comment - Spacer - Share
            // If we want [Like] ... [Comment] ..., we can keep it.
            // Or if we want [Like] [Comment] (left aligned), we remove spacers.
            // The original likely distributed them. with 3 items.
            // With 2 items, [Like] --Spacer-- [Comment] might look weird if they are at edges.
            // Usually [Like] [Space] [Comment] [Spacer] ...
            // Let's assume user wants them distributed or left.
            // I'll keep the logic simple: Like ... Comment. 
            // Actually, usually in these UIs (like IG/Twitter), it's Like, Comment, Share, all left-aligned or distributed.
            // I will remove the LAST Spacer and Share.
            // Leaving: Like ... Spacer ... Comment. This pushes Comment to the right? 
            // Let's look at line 175: HStack(spacing: 0).
            // So: Button - Spacer - Button - Spacer - Button.
            // If I remove the last Spacer and Button, it becomes: Button - Spacer - Button.
            // This pushes the second button to the far right. That might be okay, or might be intended to be [Like] [Comment] (left).
            // Since I can't see the exact visual preference, I will try to make them Left Aligned if it looks weird split.
            // BUT, strictly removing "Share" as requested.
            // Reference: "Do not change any other UI elements...".
            // So I will only remove the Share button and its preceding Spacer. 
            // Result: Like ... Comment. (Comment on far right).
            // Wait, if I remove the spacer BEFORE the share button, then the layout is Like ... Comment.
            // If there's a spacer between like and comment, then Comment is on the right.
            // If I want them left aligned, I'd remove the spacer between Like and Comment too.
            // But I should minimize changes.
            // Let's remove the *last* spacer and the share button.
        }
        .padding(.horizontal, 8)
        .buttonStyle(.plain)
    }
    
    // MARK: - Comments List Section
    private var commentsListSection: some View {
        LazyVStack(spacing: 16) {
            ForEach(viewModel.comments) { comment in
                CommentRowView(
                    comment: comment,
                    onLike: { viewModel.toggleCommentLike(comment.id) },
                    onReply: { 
                        replyingTo = comment
                        newComment = "@\(comment.author) " // Prefix with mention
                        isCommentFieldFocused = true 
                    },
                    onDelete: { viewModel.deleteComment(comment.id) }
                )
                .environmentObject(themeManager)
            }
        }
    }
    
    // MARK: - Empty Comments State
    private var emptyCommentsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 64, weight: .thin))
                .foregroundColor(themeManager.colors.textMuted)
                .padding(.top, 80)
            
            VStack(spacing: 8) {
                Text("No comments yet")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("Be the first to share your thoughts")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.vertical, 60)
    }
    
    // MARK: - Comment Input Bar
    private var commentInputBar: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(themeManager.colors.borderColor)
            
            HStack(spacing: 12) {
                // Avatar (User's own)
                 Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundColor(themeManager.colors.accentBlue)
                
                // Text Field
                HStack {
                    TextField(
                        replyingTo != nil ? "Reply to \(replyingTo!.author)..." : "Write a comment...",
                        text: $newComment,
                        axis: .vertical
                    )
                    .font(.body)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1...4)
                    .focused($isCommentFieldFocused)
                    
                    if !newComment.isEmpty {
                        Button {
                            newComment = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(themeManager.colors.inputBackground)
                .cornerRadius(20)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(themeManager.colors.borderColor, lineWidth: 1))
                
                // Send Button
                Button {
                    sendComment()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundColor(canSendComment ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                }
                .disabled(!canSendComment)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(themeManager.colors.background)
        }
    }
    
    private var canSendComment: Bool {
        !newComment.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    // MARK: - Actions
    private func performLikeAnimation() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            likeAnimationScale = 1.3
        }
        
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        
        viewModel.toggleLike()
        
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1)) {
            likeAnimationScale = 1.0
        }
    }
    
    private func sendComment() {
        let commentText = newComment
        newComment = "" // clear immediately
        
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        
        if let replyTo = replyingTo {
            viewModel.addReply(to: replyTo.id, text: commentText)
            replyingTo = nil
        } else {
            viewModel.addComment(commentText)
        }
        
        isCommentFieldFocused = false
    }
}

// MARK: - Comment Row View
struct CommentRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let comment: Comment
    let onLike: () -> Void
    let onReply: () -> Void
    let onDelete: () -> Void
    @State private var likeScale: CGFloat = 1.0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                // Avatar
                if let urlString = comment.authorAvatarUrl, let url = URL(string: urlString) {
                     AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        themeManager.colors.textMuted.opacity(0.3)
                    }
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                } else {
                    Image(systemName: comment.avatarSystemName)
                        .font(.title3)
                        .foregroundColor(themeManager.colors.accentBlue)
                        .frame(width: 36, height: 36)
                        .background(themeManager.colors.inputBackground)
                        .clipShape(Circle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    // Author & Time
                    HStack(spacing: 8) {
                        Text(comment.author)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(themeManager.colors.textPrimary)
                        
                        Text(comment.timeAgo)
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                        
                        Spacer()
                        
                        // Delete Option (3 dots)
                        // Simplified check: Allow delete for everyone for now, or check ID if available
                        // Ideally: if comment.authorId == currentUserId || isAdmin
                        Menu {
                            Button(role: .destructive, action: onDelete) {
                                Label("Delete", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .foregroundColor(themeManager.colors.textSecondary)
                                .font(.caption)
                                .padding(8)
                        }
                    }
                    
                    // Comment Text
                    Text(comment.text)
                        .font(.body)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .lineSpacing(2)
                    
                    // Action Buttons
                    HStack(spacing: 20) {
                        Button {
                            performCommentLike()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: comment.didLike ? "heart.fill" : "heart")
                                    .font(.subheadline)
                                    .foregroundColor(comment.didLike ? themeManager.colors.statusDanger : themeManager.colors.textSecondary)
                                    .scaleEffect(likeScale)
                                
                                if comment.likes > 0 {
                                    Text("\(comment.likes)")
                                        .font(.caption)
                                        .foregroundColor(themeManager.colors.textSecondary)
                                }
                            }
                        }
                        
                        Button(action: onReply) {
                            Text("Reply")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(12)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
    
    private func performCommentLike() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            likeScale = 1.3
        }
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        onLike()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1)) {
            likeScale = 1.0
        }
    }
}
