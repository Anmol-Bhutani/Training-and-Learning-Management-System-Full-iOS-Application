
import SwiftUI
import PhotosUI

struct UploadContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = UploadContentViewModel()
    @Environment(\.dismiss) private var dismiss
    var onSave: ((LessonModel) -> Void)?
    
    var body: some View {
        ZStack {
            themeManager.colors.backgroundAlt.ignoresSafeArea()
            
            VStack(spacing: 0) {
                headerView
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Content Details")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        
                        contentTypeSection
                        titleField
                        durationField
                        
                        if let fileName = viewModel.uploadedFileName {
                            fileCard(name: fileName, size: viewModel.uploadedFileSize ?? "")
                        } else {
                            uploadButton
                        }
                    }
                    .padding(20)
                }
                
                footerView
            }
        }
        .onChange(of: viewModel.selectedVideoItem) { _, newItem in
            Task {
                await viewModel.loadVideo(from: newItem)
            }
        }
        .onChange(of: viewModel.durationMinutes) { _, newValue in
            let filtered = newValue.filter { $0.isNumber }
            if filtered != newValue {
                viewModel.durationMinutes = filtered
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Text("Upload Material")
                .font(.headline)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
        }
        .padding()
        .background(themeManager.colors.background)
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(themeManager.colors.textPrimary.opacity(0.1)),
            alignment: .bottom
        )
    }
    
    private var contentTypeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What are you uploading?")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(ContentType.allCases.filter { $0 != .quiz }) { type in
                    ContentTypeCard(
                        type: type,
                        isSelected: viewModel.selectedType == type
                    ) {
                        viewModel.selectedType = type
                    }
                }
            }
        }
    }
    
    private var titleField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Title")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            TextField("e.g., Week 1 Lecture Notes", text: $viewModel.title)
                .padding()
                .background(themeManager.colors.cardBackground)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
                .foregroundColor(themeManager.colors.textPrimary)
        }
    }
    
    private var durationField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Estimated Duration (minutes)")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            TextField("e.g., 15", text: $viewModel.durationMinutes)
                .keyboardType(.numberPad)
                .padding()
                .background(themeManager.colors.cardBackground)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
                .foregroundColor(themeManager.colors.textPrimary)
        }
    }
    
    private var textOptionPicker: some View {
        HStack(spacing: 0) {
            Button(action: { viewModel.isManualText = false }) {
                Text("Upload File")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(!viewModel.isManualText ? themeManager.colors.accentBlue : Color.clear)
                    .foregroundColor(!viewModel.isManualText ? themeManager.colors.textPrimary : themeManager.colors.textSecondary)
            }
            
            Button(action: { viewModel.isManualText = true }) {
                Text("Write Content")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(viewModel.isManualText ? themeManager.colors.accentBlue : Color.clear)
                    .foregroundColor(viewModel.isManualText ? themeManager.colors.textPrimary : themeManager.colors.textSecondary)
            }
        }
        .background(themeManager.colors.cardBackground)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
    
    @State private var isImporterPresented = false
    
    private var uploadButton: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.selectedType == .text {
                descriptionEditor
            } else {
                Text("File")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                fileUploadSection
            }
        }
    }
    
    private var descriptionEditor: some View {
         VStack(alignment: .leading, spacing: 12) {
             Text("Description")
                 .font(.system(size: 14, weight: .semibold))
                 .foregroundColor(themeManager.colors.textPrimary)
             
             ZStack(alignment: .topLeading) {
                 if viewModel.description.isEmpty {
                     Text("Enter lesson description...")
                         .foregroundColor(themeManager.colors.textSecondary.opacity(0.5))
                         .padding(.top, 12)
                         .padding(.leading, 12)
                 }
                 
                 TextEditor(text: $viewModel.description)
                     .frame(minHeight: 150)
                     .scrollContentBackground(.hidden)
                     .padding(8)
                     .background(Color.clear)
                     .foregroundColor(themeManager.colors.textPrimary)
             }
             .background(themeManager.colors.cardBackground)
             .cornerRadius(8)
             .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
         }
    }
    
    private var manualTextEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lesson Content")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            ZStack(alignment: .topLeading) {
                if viewModel.textContent.isEmpty {
                    Text("Type your lesson content here...")
                        .foregroundColor(themeManager.colors.textSecondary.opacity(0.5))
                        .padding(.top, 12)
                        .padding(.leading, 12)
                }
                
                TextEditor(text: $viewModel.textContent)
                    .frame(minHeight: 200)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Color.clear)
                    .foregroundColor(themeManager.colors.textPrimary)
            }
            .background(themeManager.colors.cardBackground)
            .cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
        }
    }
    
    private var fileUploadSection: some View {
        VStack(spacing: 0) {
            if viewModel.selectedType != .quiz {
                if isVideo {
                    PhotosPicker(selection: $viewModel.selectedVideoItem, matching: .videos) {
                        uploadButtonLabel
                    }
                } else {
                    Button(action: { isImporterPresented = true }) {
                        uploadButtonLabel
                    }
                    .fileImporter(
                        isPresented: $isImporterPresented,
                        allowedContentTypes: [.pdf, .text, .plainText, .data, .presentation, UTType(filenameExtension: "pptx")!, UTType(filenameExtension: "ppt")!],
                        allowsMultipleSelection: false
                    ) { (result: Result<[URL], Error>) in
                        switch result {
                        case .success(let urls):
                            if let url = urls.first {
                                viewModel.handleDocumentSelection(result: .success(url))
                            }
                        case .failure(let error):
                            viewModel.handleDocumentSelection(result: .failure(error))
                        }
                    }
                }
            }
        }
    }
    
    private var uploadButtonLabel: some View {
        HStack {
            Image(systemName: "arrow.up.doc.fill")
            Text("Choose File")
        }
        .font(.headline)
        .foregroundColor(themeManager.colors.accentBlue)
        .padding()
        .frame(maxWidth: .infinity)
        .background(themeManager.colors.accentBlue.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.accentBlue.opacity(0.3), lineWidth: 1)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(style: StrokeStyle(dash: [5]))
                        .foregroundColor(themeManager.colors.accentBlue.opacity(0.5))
                )
        )
    }
    
    private var isVideo: Bool {
        viewModel.selectedType == .video
    }
    

    
    private func fileCard(name: String, size: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(themeManager.colors.accentPurple.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "doc.text.fill")
                    .foregroundColor(themeManager.colors.accentPurple)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("\(size) • Ready to upload")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Button(action: { viewModel.removeFile() }) {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
    }
    
    private var footerView: some View {
        HStack(spacing: 16) {
            Button(action: {
                if let newLesson = viewModel.createLesson() {
                    onSave?(newLesson)
                    dismiss()
                }
            }) {
                HStack {
                    Text("Upload Material")
                    Image(systemName: "arrow.right")
                }
            }
            .font(.headline)
            .foregroundColor(themeManager.colors.textPrimary)
            .padding()
            .frame(maxWidth: .infinity)
            .background(themeManager.colors.accentBlue)
            .cornerRadius(12)
        }
        .padding()
        .background(themeManager.colors.background)
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(themeManager.colors.borderColor),
            alignment: .top
        )
    }
}
