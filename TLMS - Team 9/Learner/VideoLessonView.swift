

import SwiftUI
import AVKit
import Supabase

struct VideoLessonView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let courseId: UUID
    let courseTitle: String
    let lesson: LessonModel
    let instructorName: String
    let lessonIndex: Int
    let totalLessons: Int
    var isPreview: Bool = false
    var isAlreadyCompleted: Bool = false
    var onMarkAsCompleted: ((Int, Int) -> Void)? = nil
    var onNavigateToNext: (() -> Void)? = nil
    var onNavigateToPrevious: (() -> Void)? = nil 
    
    @Environment(\.dismiss) private var dismiss

    @State private var isPlaying = false
    @State private var isMuted = false
    @State private var progress: CGFloat = 0.0
    @State private var selectedTab: Tab = .overview
    @State private var showCompletedAlert = false
    @State private var isMarkingComplete = false
    @State private var isCompleted = false
    @State private var player: AVPlayer?
    @State private var videoLoadError: String?
    @State private var isLoading = true

    enum Tab: String, CaseIterable {
        case overview = "Overview"
        case resources = "Resources"
        case comments = "Comments"
    }

    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        videoPlayer
                        titleSection
                        tabs
                        tabContent
                    }
                    .padding(.bottom, 120)
                }

                bottomNavigation
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            if isAlreadyCompleted {
                isCompleted = true
            }
            // Register content for the assistant
            AssistantContentManager.shared.updateContent(
                title: "Lesson: \(lesson.title)",
                content: lesson.info.isEmpty ? "This is a video lesson about \(lesson.title)." : lesson.info
            )
        }
        .onDisappear {
            AssistantContentManager.shared.clearContent()
        }
        .alert("Lesson Completed", isPresented: $showCompletedAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    private func initializePlayer() {
        guard let urlString = lesson.contentURL, !urlString.isEmpty else {
            videoLoadError = "No video URL available"
            isLoading = false
            return
        }
        
        isLoading = true
        videoLoadError = nil
        
        Task {
            do {
                let finalURL: URL
                
                // 1. Generate Signed URL if it's a Supabase path
                if urlString.contains("/storage/v1/object/public/") {
                    let bucketName = "course-content"
                    if let range = urlString.range(of: "/\(bucketName)/") {
                        let path = String(urlString[range.upperBound...])
                        print("🔐 VideoLessonView: Generating signed URL for path: \(path)")
                        
                        let signed = try await SupabaseService.shared.client.storage
                            .from(bucketName)
                            .createSignedURL(path: path, expiresIn: 3600)
                        finalURL = signed
                    } else if let fallbackURL = URL(string: urlString) {
                        finalURL = fallbackURL
                    } else {
                        throw NSError(domain: "VideoLessonView", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid video URL format"])
                    }
                } else if let url = URL(string: urlString) {
                    finalURL = url
                } else {
                    throw NSError(domain: "VideoLessonView", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid video URL"])
                }
                
                print("🎥 VideoLessonView: Initializing player with URL: \(finalURL.absoluteString)")
                
                await MainActor.run {
                    self.player = AVPlayer(url: finalURL)
                    self.isLoading = false
                }
            } catch {
                print("❌ VideoLessonView Error: \(error.localizedDescription)")
                await MainActor.run {
                    self.videoLoadError = "Failed to load video: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
}

// MARK: - Header
extension VideoLessonView {
    var header: some View {
        HStack(spacing: 14) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .foregroundColor(themeManager.colors.textPrimary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Course: \(courseTitle)")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
                Text(lesson.title)
                    .font(.headline.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding()
        .background(themeManager.colors.background)
    }
}

// MARK: - Video Player
extension VideoLessonView {
    var videoPlayer: some View {
        ZStack {
            // Error state
            if let error = videoLoadError {
                Rectangle()
                    .fill(themeManager.colors.accentBlue.opacity(0.3))
                    .frame(height: 230)
                    .overlay(Color.black.opacity(0.45))
                    .overlay(
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.largeTitle)
                                .foregroundColor(.yellow)
                            Text(error)
                                .foregroundColor(.white)
                                .font(.caption)
                        }
                    )
            }
            // Video player
            else if let player = player {
                VideoPlayer(player: player)
                    .frame(height: 230)
                    .cornerRadius(12)
                    .onAppear {
                        player.isMuted = isMuted
                    }
                    .onChange(of: isMuted) { newValue in
                        player.isMuted = newValue
                    }
            } else if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(.white)
                    Text("Loading video...")
                        .foregroundColor(.gray)
                        .font(.caption)
                }
                .frame(height: 230)
            }

            // Controls Overlay
            if !isPlaying {
                Rectangle()
                    .fill(Color.black.opacity(0.45))
                    .frame(height: 230)
                    .cornerRadius(12)

                HStack(spacing: 44) {
                    playerIcon("gobackward.10")

                    Button {
                        player?.play()
                        isPlaying = true
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white)
                            .frame(width: 68, height: 68)
                            .background(themeManager.colors.accentBlue)
                            .clipShape(Circle())
                    }

                    playerIcon("goforward.10")
                }
            } else {
                // Video info/controls overlay (bottom part)
                VStack {
                    Spacer()
                    
                    VStack(spacing: 8) {
                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.3))
                                    .frame(height: 4)
                                
                                Capsule()
                                    .fill(themeManager.colors.accentBlue)
                                    .frame(width: geo.size.width * progress, height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                }
                .frame(height: 230)
            }
        }
        .onAppear {
            initializePlayer()
        }
    }

    func playerIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.title2)
            .foregroundColor(.white)
    }
}

// MARK: - Title Section
extension VideoLessonView {
    var titleSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(lesson.title)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textPrimary)

            HStack(spacing: 8) {
                Image(systemName: "person.fill")
                Text("Instructor: \(instructorName)")
            }
            .font(.subheadline)
            .foregroundColor(themeManager.colors.textSecondary)

            Button {
                if !isCompleted {
                    onMarkAsCompleted?(lessonIndex, totalLessons)
                    withAnimation {
                        isCompleted = true
                        showCompletedAlert = true
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: isCompleted ? "checkmark.circle.fill" : "checkmark.seal.fill")
                    Text(isCompleted ? "Completed" : "Mark as Completed")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isCompleted ? themeManager.colors.statusSuccess : themeManager.colors.accentBlue)
                .foregroundColor(.white)
                .cornerRadius(18)
            }
            .disabled(isCompleted)
        }
        .padding(.horizontal)
    }
}

// MARK: - Tabs
extension VideoLessonView {
    var tabs: some View {
        HStack(spacing: 28) {
            ForEach(Tab.allCases, id: \.self) { tab in
                VStack(spacing: 8) {
                    Text(tab.rawValue)
                        .fontWeight(.semibold)
                        .foregroundColor(selectedTab == tab ? themeManager.colors.textPrimary : themeManager.colors.textSecondary)

                    Rectangle()
                        .fill(selectedTab == tab ? themeManager.colors.accentBlue : .clear)
                        .frame(height: 3)
                }
                .onTapGesture {
                    selectedTab = tab
                }
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Tab Content
extension VideoLessonView {
    var tabContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            if selectedTab == .overview {
                Text(lesson.info.isEmpty ? "No description available for this lesson." : lesson.info)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineSpacing(6)
            }

            if selectedTab == .resources {
                Text("No resources available.")
                    .foregroundColor(themeManager.colors.textSecondary)
            }

            if selectedTab == .comments {
                Text("Comments are disabled for this lesson.")
                    .foregroundColor(themeManager.colors.textSecondary)
            }
        }
        .padding()
    }
}

// MARK: - Bottom Navigation
extension VideoLessonView {
    var bottomNavigation: some View {
        HStack(spacing: 16) {
            if isPreview {
                Button { } label: {
                    HStack {
                        Image(systemName: "lock.fill")
                        Text("Enroll to Continue")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(themeManager.colors.accentBlue)
                    .foregroundColor(.white)
                    .cornerRadius(16)
                }
            } else {
                Button {
                    onNavigateToPrevious?()
                } label: {
                    HStack {
                        Image(systemName: "arrow.left")
                        Text("Previous")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(themeManager.colors.borderColor)
                    )
                    .foregroundColor(themeManager.colors.textPrimary)
                }
                .disabled(lessonIndex == 0)
                .opacity(lessonIndex == 0 ? 0.5 : 1.0)

                Button {
                    onNavigateToNext?()
                } label: {
                    HStack {
                        Text("Next Lesson")
                        Image(systemName: "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(themeManager.colors.accentBlue)
                    .foregroundColor(.white)
                    .cornerRadius(16)
                }
                .disabled(lessonIndex >= totalLessons - 1)
                .opacity(lessonIndex >= totalLessons - 1 ? 0.5 : 1.0)
            }
        }
        .padding()
        .background(themeManager.colors.background)
    }
}
