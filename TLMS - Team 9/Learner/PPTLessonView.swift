

import SwiftUI
import WebKit
import Supabase
import Combine

struct PPTLessonView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let courseId: UUID
    let courseTitle: String
    let lesson: LessonModel
    let instructorName: String
    let lessonIndex: Int
    let totalLessons: Int
    let isAlreadyCompleted: Bool
    
    var onMarkAsCompleted: ((Int, Int) -> Void)? = nil
    var onNavigateToNext: (() -> Void)? = nil
    var onNavigateToPrevious: (() -> Void)? = nil
    
    @Environment(\.dismiss) private var dismiss
    @State private var signedURL: URL?
    @State private var isCompleted: Bool = false
    @State private var showCompletedAlert: Bool = false
    @State private var isMarkingComplete: Bool = false
    @State private var isLoading: Bool = true
    
    private var courseProgress: Double {
        guard totalLessons > 0 else { return 0 }
        return Double(lessonIndex + 1) / Double(totalLessons)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Top Bar
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(themeManager.colors.accentBlue)
                    Text("Back")
                        .foregroundColor(themeManager.colors.accentBlue)
                }
                
                Spacer()
                
                Text(lesson.type.rawValue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(8)
                
                Spacer()
                
                // Placeholder for symmetry
                Image(systemName: "ellipsis")
                    .foregroundColor(.clear)
            }
            .padding()
            
            // Content
            if let presentationUrl = signedURL {
                ZStack {
                    PPTWebView(url: presentationUrl, isLoading: $isLoading)
                        .opacity(isLoading ? 0 : 1)
                    
                    if isLoading {
                        VStack(spacing: 20) {
                            ProgressView()
                                .tint(themeManager.colors.accentBlue)
                                .scaleEffect(1.5)
                            Text("Loading Presentation...")
                                .foregroundColor(themeManager.colors.textSecondary)
                                .font(.subheadline)
                        }
                    }
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(themeManager.colors.statusWarning)
                    Text("No presentation file available")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                .frame(maxHeight: .infinity)
            }
            
            // Bottom Info & Progress
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lesson.title)
                            .font(.title3.bold())
                            .foregroundColor(themeManager.colors.textPrimary)
                        Text(instructorName)
                            .font(.subheadline)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(Int(courseProgress * 100))%")
                            .font(.headline)
                            .foregroundColor(themeManager.colors.accentBlue)
                        Text("Course Progress")
                            .font(.caption2)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                
                themeManager.colors.borderColor.frame(height: 1).opacity(0.1)
                
                // Action Buttons
                HStack(spacing: 16) {
                    Button(action: markAsCompleted) {
                        HStack {
                            Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                            Text(isCompleted ? "Completed" : "Mark as Completed")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isCompleted ? themeManager.colors.statusSuccess : themeManager.colors.accentBlue)
                        .cornerRadius(12)
                    }
                    .disabled(isMarkingComplete || isCompleted)
                    .overlay(
                        Group {
                            if isMarkingComplete {
                                ProgressView().tint(.white)
                            }
                        }
                    )
                }
                
                // Navigation
                HStack {
                    Button(action: { onNavigateToPrevious?() }) {
                        HStack {
                            Image(systemName: "arrow.left")
                            Text("Previous")
                        }
                        .foregroundColor(themeManager.colors.textPrimary)
                    }
                    .disabled(lessonIndex == 0)
                    
                    Spacer()
                    
                    Button(action: { onNavigateToNext?() }) {
                        HStack {
                            Text("Next")
                            Image(systemName: "arrow.right")
                        }
                        .foregroundColor(themeManager.colors.textPrimary)
                    }
                    .disabled(lessonIndex == totalLessons - 1)
                }
                .padding(.top, 8)
            }
            .padding(24)
            .background(themeManager.colors.cardBackground)
            .cornerRadius(30, corners: [.topLeft, .topRight])
            .shadow(color: Color.black.opacity(0.1), radius: 10, y: -5)
        }
        .navigationBarHidden(true)
        .onAppear {
            isCompleted = isAlreadyCompleted
            loadSignedURL()
            
            // Register content for the assistant
            AssistantContentManager.shared.updateContent(
                title: "Lesson: \(lesson.title)",
                content: lesson.info.isEmpty ? "This is a presentation lesson about \(lesson.title)." : lesson.info
            )
        }
        .onDisappear {
            AssistantContentManager.shared.clearContent()
        }
    }
    
    private func loadSignedURL() {
        guard let urlString = lesson.contentURL else {
            isLoading = false
            return
        }
        
        Task {
            do {
                // Check if it's a Supabase storage URL
                if urlString.contains("/storage/v1/object/public/") {
                    // Attempt to extract path
                    // Format: .../public/course-content/path/to/file
                     let bucketName = "course-content"
                    if let range = urlString.range(of: "/\(bucketName)/") {
                        let path = String(urlString[range.upperBound...])
                        
                        print("🔐 PPTLessonView: Generating signed URL for path: \(path)")
                        
                        let signed = try await SupabaseService.shared.client.storage
                            .from(bucketName)
                            .createSignedURL(path: path, expiresIn: 3600) // 1 hour
                        
                        await MainActor.run {
                            self.signedURL = signed
                            self.isLoading = false
                        }
                        return
                    }
                }
                
                // Fallback: Use original URL if not matching pattern or extraction failed
                if let url = URL(string: urlString) {
                    await MainActor.run {
                        self.signedURL = url
                        self.isLoading = false
                    }
                }
            } catch {
                print("❌ PPTLessonView: Failed to sign URL: \(error)")
                // Fallback to original
                if let url = URL(string: urlString) {
                    await MainActor.run {
                        self.signedURL = url
                        self.isLoading = false
                    }
                }
            }
        }
    }
    
    private func markAsCompleted() {
        guard !isCompleted else { return }
        isMarkingComplete = true
        onMarkAsCompleted?(lessonIndex, totalLessons)
        
        // Simulate network delay for effect
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isCompleted = true
            isMarkingComplete = false
        }
    }
    
    // MARK: - WebView Helper
    struct PPTWebView: UIViewRepresentable {
        let url: URL
        @Binding var isLoading: Bool
        
        func makeCoordinator() -> Coordinator {
            Coordinator(self)
        }
        
        func makeUIView(context: Context) -> WKWebView {
            let config = WKWebViewConfiguration()
            let webView = WKWebView(frame: .zero, configuration: config)
            webView.navigationDelegate = context.coordinator
            webView.backgroundColor = .clear
            webView.isOpaque = false // Match app dark theme mostly
            return webView
        }
        
        func updateUIView(_ uiView: WKWebView, context: Context) {
            // Only load if not already loading the same URL
            if uiView.url != url {
                let request = URLRequest(url: url)
                uiView.load(request)
            }
        }
        
        class Coordinator: NSObject, WKNavigationDelegate {
            var parent: PPTWebView
            
            init(_ parent: PPTWebView) {
                self.parent = parent
            }
            
            func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
                DispatchQueue.main.async {
                    self.parent.isLoading = true
                }
            }
            
            func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                DispatchQueue.main.async {
                    self.parent.isLoading = false
                }
            }
            
            func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
                DispatchQueue.main.async {
                    self.parent.isLoading = false
                }
            }
        }
    }
    
}
