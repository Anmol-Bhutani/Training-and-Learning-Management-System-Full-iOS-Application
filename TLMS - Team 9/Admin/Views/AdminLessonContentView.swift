import SwiftUI
import AVKit
import PDFKit
import Supabase

struct AdminLessonContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let lesson: LessonModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var signedURL: URL?
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Lesson Header
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: lesson.type.icon)
                                    .font(.title2)
                                    .foregroundColor(themeManager.colors.accentBlue)
                                Text(lesson.type.rawValue.uppercased())
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.accentBlue)
                            }
                            
                            Text(lesson.title)
                                .font(.system(.title2, design: .rounded).bold())
                                .foregroundColor(themeManager.colors.textPrimary)
                            
                            if let duration = lesson.duration {
                                HStack(spacing: 6) {
                                    Image(systemName: "clock")
                                    Text(duration)
                                }
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                            }
                        }
                        .padding()
                        
                        // Content based on lesson type
                        contentView
                    }
                }
            }
            .navigationTitle("Preview Content")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(themeManager.colors.accentBlue)
                }
            }
            .onAppear {
                loadSignedURL()
            }
        }
    }
    
    @ViewBuilder
    private var contentView: some View {
        switch lesson.type {
        case .video:
            videoPlayerView
        case .pdf:
            pdfViewerView
        case .quiz:
            quizInfoView
        case .text, .ppt:
            generalContentView
        }
    }
    
    // MARK: - Video Player
    private var videoPlayerView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let url = signedURL {
                VideoPlayerWrapper(url: url)
                    .frame(height: 250)
                    .cornerRadius(12)
                    .padding(.horizontal)
            } else if isLoading {
                VStack(spacing: 12) {
                    ProgressView().tint(themeManager.colors.accentBlue)
                    Text("Loading video...")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 250)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "video.slash")
                        .font(.largeTitle)
                        .foregroundColor(themeManager.colors.textMuted)
                    Text("No video URL available")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 250)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - General Content (TXT, PPT)
    private var generalContentView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let contentURL = lesson.contentURL, let url = URL(string: contentURL) {
                VStack(spacing: 12) {
                    Image(systemName: lesson.type == .text ? "doc.text" : "doc.richtext")
                        .font(.system(size: 60))
                        .foregroundColor(themeManager.colors.accentBlue)
                    Text("Content Available")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(themeManager.colors.textPrimary)
                    Text("This lesson contains a \(lesson.type.rawValue.uppercased()) file.")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    Link(destination: url) {
                        HStack {
                            Image(systemName: "arrow.down.circle.fill")
                            Text("Open File")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal, 40)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.slash")
                        .font(.largeTitle)
                        .foregroundColor(themeManager.colors.textMuted)
                    Text("No content URL available")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - PDF Viewer
    private var pdfViewerView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let url = signedURL {
                PDFKitView(url: url)
                    .frame(height: 500)
                    .cornerRadius(12)
                    .padding(.horizontal)
            } else if isLoading {
                VStack(spacing: 12) {
                    ProgressView().tint(themeManager.colors.accentBlue)
                    Text("Loading PDF...")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 500)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.slash")
                        .font(.largeTitle)
                        .foregroundColor(themeManager.colors.textMuted)
                    Text("No PDF URL available")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Quiz Info
    private var quizInfoView: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(spacing: 12) {
                Image(systemName: "list.clipboard")
                    .font(.system(size: 60))
                    .foregroundColor(themeManager.colors.accentBlue)
                Text("Quiz Content")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(themeManager.colors.textPrimary)
                Text("This lesson contains a quiz. Interactive quiz preview is not available in admin view.")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
            .background(themeManager.colors.cardBackground)
            .cornerRadius(12)
            .padding(.horizontal)
            
            if let quizId = lesson.quizId {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quiz Details")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    HStack {
                        Text("Quiz ID:")
                            .foregroundColor(themeManager.colors.textSecondary)
                        Text(quizId.uuidString)
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                }
                .padding()
                .background(themeManager.colors.cardBackground)
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
    }
    
    private func loadSignedURL() {
        guard let urlString = lesson.contentURL else {
            isLoading = false
            return
        }
        
        Task {
            do {
                if urlString.contains("/storage/v1/object/public/") {
                    let bucketName = "course-content"
                    if let range = urlString.range(of: "/\(bucketName)/") {
                        let path = String(urlString[range.upperBound...])
                        let signed = try await SupabaseService.shared.client.storage
                            .from(bucketName)
                            .createSignedURL(path: path, expiresIn: 3600)
                        
                        await MainActor.run {
                            self.signedURL = signed
                            self.isLoading = false
                        }
                        return
                    }
                }
                
                if let url = URL(string: urlString) {
                    await MainActor.run {
                        self.signedURL = url
                        self.isLoading = false
                    }
                }
            } catch {
                print("❌ AdminLessonContentView: Failed to sign URL: \(error)")
                if let url = URL(string: urlString) {
                    await MainActor.run {
                        self.signedURL = url
                        self.isLoading = false
                    }
                }
            }
        }
    }
}

// MARK: - Video Player Wrapper
struct VideoPlayerWrapper: View {
    let url: URL
    @State private var player: AVPlayer?
    @State private var isLoading = true
    @State private var hasError = false
    @State private var timeObserver: Any?
    
    var body: some View {
        ZStack {
            if let player = player {
                VideoPlayer(player: player)
                    .background(Color.black)
            } else {
                Color.black
            }
            
            // Loading overlay
            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                    Text("Loading video...")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.7))
            }
            
            // Error overlay
            if hasError {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.red)
                    Text("Failed to load video")
                        .font(.subheadline)
                        .foregroundColor(.white)
                    Text("Check the video URL or network connection")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.9))
            }
        }
        .onAppear {
            setupPlayer()
        }
        .onDisappear {
            cleanup()
        }
    }
    
    private func setupPlayer() {
        print("🎥 VideoPlayerWrapper: Setting up player for URL: \(url)")
        
        // Create player
        let newPlayer = AVPlayer(url: url)
        self.player = newPlayer
        
        // Observe player status
        timeObserver = newPlayer.observe(\.status, options: [.new]) { player, change in
            DispatchQueue.main.async {
                switch player.status {
                case .readyToPlay:
                    print("✅ VideoPlayerWrapper: Player ready to play")
                    isLoading = false
                    hasError = false
                    // Auto-play when ready
                    player.play()
                case .failed:
                    print("❌ VideoPlayerWrapper: Player failed - \(player.error?.localizedDescription ?? "Unknown error")")
                    isLoading = false
                    hasError = true
                case .unknown:
                    print("⏳ VideoPlayerWrapper: Player status unknown")
                @unknown default:
                    break
                }
            }
        }
        
        // Observe player errors
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: newPlayer.currentItem,
            queue: .main
        ) { notification in
            print("❌ VideoPlayerWrapper: Failed to play to end - \(notification)")
            hasError = true
            isLoading = false
        }
    }
    
    private func cleanup() {
        print("🧹 VideoPlayerWrapper: Cleaning up player")
        player?.pause()
        if let observer = timeObserver {
            player?.removeObserver(observer as! NSObject, forKeyPath: "status")
        }
        NotificationCenter.default.removeObserver(self)
        player = nil
    }
}

// MARK: - PDFKit Wrapper
struct PDFKitView: UIViewRepresentable {
    let url: URL
    
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.backgroundColor = .clear
        
        // Load PDF from URL
        if let document = PDFDocument(url: url) {
            pdfView.document = document
        }
        
        return pdfView
    }
    
    func updateUIView(_ uiView: PDFView, context: Context) {
        // No updates needed
    }
}
