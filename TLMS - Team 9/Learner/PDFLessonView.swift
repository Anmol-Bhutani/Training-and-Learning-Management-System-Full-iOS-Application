

import SwiftUI
import PDFKit
import Supabase

struct PDFLessonView: View {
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
    @State private var currentPage: Int = 0
    @State private var totalPages: Int = 0
    @State private var isCompleted: Bool = false
    @State private var showCompletedAlert: Bool = false
    @State private var isMarkingComplete: Bool = false
    @State private var loadingError: String? = nil
    @State private var isLoading: Bool = true
    
    // PDF Document
    @State private var pdfDocument: PDFDocument?
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                header
                
                // PDF Viewer
                if let pdfDoc = pdfDocument {
                    PDFViewRepresentable(document: pdfDoc, currentPage: $currentPage)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = loadingError {
                    // Error State
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(themeManager.colors.statusWarning)
                        Text("Failed to Load PDF")
                            .font(.headline)
                            .foregroundColor(themeManager.colors.textPrimary)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Retry") {
                            loadingError = nil
                            isLoading = true
                            loadPDF()
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Loading State
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(themeManager.colors.accentBlue)
                        Text("Loading PDF...")
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                
                // Page Info
                pageInfo
                
                // Bottom Navigation
                bottomNavigation
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            // Debug: Print lesson info
            print("📄 PDFLessonView opened for lesson: \(lesson.title)")
            print("📄 Lesson ID: \(lesson.id)")
            print("📄 Content URL: \(lesson.contentURL ?? "NIL - NO URL PROVIDED")")
            print("📄 Lesson Type: \(lesson.type)")
            
            if isAlreadyCompleted {
                isCompleted = true
            }
            loadPDF()
        }
        .onDisappear {
            AssistantContentManager.shared.clearContent()
        }
        .alert("Lesson Completed", isPresented: $showCompletedAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    // MARK: - Header
    var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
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
        .background(Color.black.opacity(0.3))
    }
    
    // MARK: - Page Info
    var pageInfo: some View {
        HStack {
            Text("Page \(currentPage + 1) of \(totalPages)")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(themeManager.colors.textPrimary.opacity(0.05))
    }
    
    // MARK: - Bottom Navigation
    var bottomNavigation: some View {
        VStack(spacing: 16) {
            // Page Navigation
            HStack(spacing: 16) {
                Button {
                    if currentPage > 0 {
                        currentPage -= 1
                    }
                } label: {
                    HStack {
                        Image(systemName: "chevron.left")
                        Text("Previous Page")
                    }
                    .foregroundColor(currentPage == 0 ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(themeManager.colors.textPrimary.opacity(currentPage == 0 ? 0.05 : 0.1))
                    .cornerRadius(12)
                }
                .disabled(currentPage == 0)
                
                Button {
                    if currentPage < totalPages - 1 {
                        currentPage += 1
                    }
                } label: {
                    HStack {
                        Text("Next Page")
                        Image(systemName: "chevron.right")
                    }
                    .foregroundColor(currentPage >= totalPages - 1 ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(themeManager.colors.textPrimary.opacity(currentPage >= totalPages - 1 ? 0.05 : 0.1))
                    .cornerRadius(12)
                }
                .disabled(currentPage >= totalPages - 1)
            }
            
            // Mark as Completed Button
            if !isCompleted {
                Button {
                    markAsCompleted()
                } label: {
                    HStack(spacing: 8) {
                        if isMarkingComplete {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Mark as Completed")
                        }
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                    .background(themeManager.colors.accentBlue)
                    .cornerRadius(12)
                }
                .disabled(isMarkingComplete)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Completed")
                        .foregroundColor(.white)
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
                .background(themeManager.colors.statusSuccess.opacity(0.2))
                .cornerRadius(12)
            }
            
            // Lesson Navigation
            HStack(spacing: 16) {
                Button {
                    onNavigateToPrevious?()
                } label: {
                    HStack {
                        Image(systemName: "chevron.left")
                        Text("Previous")
                    }
                    .foregroundColor(lessonIndex == 0 ? themeManager.colors.textMuted : themeManager.colors.accentBlue)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(themeManager.colors.textPrimary.opacity(0.05))
                    .cornerRadius(12)
                }
                .disabled(lessonIndex == 0)
                .opacity(lessonIndex == 0 ? 0.5 : 1.0)
                
                Button {
                    onNavigateToNext?()
                } label: {
                    HStack {
                        Text("Next Lesson")
                        Image(systemName: "chevron.right")
                    }
                    .foregroundColor(lessonIndex >= totalLessons - 1 ? themeManager.colors.textMuted : themeManager.colors.accentBlue)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(themeManager.colors.textPrimary.opacity(0.05))
                    .cornerRadius(12)
                }
                .disabled(lessonIndex >= totalLessons - 1)
                .opacity(lessonIndex >= totalLessons - 1 ? 0.5 : 1.0)
            }
        }
        .padding()
        .background(Color.black.opacity(0.3))
    }
    
    // MARK: - Functions
    private func loadPDF() {
        isLoading = true
        loadingError = nil
        
        guard let contentURL = lesson.contentURL, !contentURL.isEmpty else {
            print("❌ PDF Error: No content URL provided")
            loadingError = "No PDF URL available for this lesson."
            isLoading = false
            return
        }
        
        guard let url = URL(string: contentURL) else {
            print("❌ PDF Error: Invalid URL format: \(contentURL)")
            loadingError = "Invalid PDF URL format."
            isLoading = false
            return
        }
        
        print("📥 Loading PDF from: \(url.absoluteString)")
        
        // Load PDF from URL
        Task {
            do {
                let finalURL: URL
                
                // 1. Generate Signed URL if it's a Supabase path
                if contentURL.contains("/storage/v1/object/public/") {
                    let bucketName = "course-content"
                    if let range = contentURL.range(of: "/\(bucketName)/") {
                        let path = String(contentURL[range.upperBound...])
                        print("🔐 PDFLessonView: Generating signed URL for path: \(path)")
                        
                        let signed = try await SupabaseService.shared.client.storage
                            .from(bucketName)
                            .createSignedURL(path: path, expiresIn: 3600)
                        finalURL = signed
                    } else {
                        finalURL = url
                    }
                } else {
                    finalURL = url
                }
                
                print("📥 Downloading PDF from final URL: \(finalURL.absoluteString)")
                let (data, response) = try await URLSession.shared.data(from: finalURL)
                
                // Check HTTP response
                if let httpResponse = response as? HTTPURLResponse {
                    print("📥 PDF Response status: \(httpResponse.statusCode)")
                    guard httpResponse.statusCode == 200 else {
                        await MainActor.run {
                            loadingError = "Server returned error: \(httpResponse.statusCode)"
                            isLoading = false
                        }
                        return
                    }
                }
                
                print("📥 PDF Data received: \(data.count) bytes")
                
                if let document = PDFDocument(data: data) {
                    print("✅ PDF loaded successfully with \(document.pageCount) pages")
                    
                    // Extract full text for the assistant
                    var fullText = ""
                    for i in 0..<document.pageCount {
                        if let page = document.page(at: i) {
                            fullText += (page.string ?? "") + "\n"
                        }
                    }
                    
                    await MainActor.run {
                        self.pdfDocument = document
                        self.totalPages = document.pageCount
                        self.isLoading = false
                        
                        // Register full content for the assistant
                        AssistantContentManager.shared.updateContent(
                            title: "Lesson: \(lesson.title)",
                            content: fullText.isEmpty ? (lesson.info.isEmpty ? "This is a PDF lesson about \(lesson.title)." : lesson.info) : fullText
                        )
                    }
                } else {
                    print("❌ PDF Error: Could not create PDFDocument from data")
                    await MainActor.run {
                        loadingError = "Invalid PDF file format or corrupted data."
                        isLoading = false
                    }
                }
            } catch {
                print("❌ PDF Download Error: \(error.localizedDescription)")
                await MainActor.run {
                    loadingError = "Download failed: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }
    }
    
    private func markAsCompleted() {
        guard !isCompleted else { return }
        
        isMarkingComplete = true
        
        // Call the completion callback
        onMarkAsCompleted?(lessonIndex, totalLessons)
        
        // Update local state
        isCompleted = true
        isMarkingComplete = false
        showCompletedAlert = true
    }
}

// MARK: - PDFView Representable
struct PDFViewRepresentable: UIViewRepresentable {
    let document: PDFDocument
    @Binding var currentPage: Int
    
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.backgroundColor = .clear
        
        // Set up page change notification
        NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: pdfView,
            queue: .main
        ) { _ in
            if let currentPDFPage = pdfView.currentPage {
                let pageIndex = document.index(for: currentPDFPage)
                currentPage = pageIndex
            }
        }
        
        return pdfView
    }
    
    func updateUIView(_ pdfView: PDFView, context: Context) {
        if let page = document.page(at: currentPage) {
            pdfView.go(to: page)
        }
    }
}
