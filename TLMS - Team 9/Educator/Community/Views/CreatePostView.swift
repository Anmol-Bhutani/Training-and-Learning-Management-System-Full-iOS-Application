//
//  CreatePostView.swift
//  TLMS - Team 9
//
//  Created by Automation on 14/01/26.
//

import SwiftUI

import PhotosUI

struct CreatePostView: View {
    @StateObject private var vm: CreatePostViewModel
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    var onPostCreated: ((Post) -> Void)?
    
    // Attachment State
    @State private var selectedItem: PhotosPickerItem?
    @State private var showLinkAlert = false
    @State private var linkInput = ""
    @State private var showDocumentPicker = false
    
    init(group: CommunityGroup?, onPostCreated: ((Post) -> Void)? = nil) {
        _vm = StateObject(wrappedValue: CreatePostViewModel(group: group))
        self.onPostCreated = onPostCreated
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // User Header
                    HStack(spacing: 12) {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 40, height: 40)
                            .foregroundColor(themeManager.colors.textMuted)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(vm.authorName)
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textPrimary)
                            Text(vm.groupName)
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                        Spacer()
                    }
                    .padding()
                    
                    Divider().overlay(themeManager.colors.borderColor)
                    
                    // Text Editor
                    ZStack(alignment: .topLeading) {
                        if vm.content.isEmpty {
                            Text("What's the topic?")
                                .foregroundColor(themeManager.colors.textMuted)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        
                        TextEditor(text: $vm.content)
                            .scrollContentBackground(.hidden)
                            .background(Color.clear)
                            .foregroundColor(themeManager.colors.textPrimary)
                    }
                    .padding()
                    
                    // Attachments Preview (Simple)
                    if let url = vm.attachmentUrl {
                        HStack {
                            Image(systemName: "link")
                            Text("Attachment: \(url)")
                                .lineLimit(1)
                            Spacer()
                            Button {
                                vm.attachmentUrl = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                            }
                        }
                        .padding()
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                    
                    Spacer()
                    
                    // Bottom Toolbar
                    HStack(spacing: 24) {
                        // Photos
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            Image(systemName: "photo")
                                .font(.title2)
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                        .onChange(of: selectedItem) { newItem in
                            Task {
                                // In a real app, upload here.
                                // For now, we simulate an image attachment string
                                if let _ = newItem {
                                    vm.attachmentUrl = "[Image Attachment]"
                                }
                            }
                        }
                        
                        // Documents
                        Button {
                            showDocumentPicker = true
                        } label: {
                            Image(systemName: "doc")
                                .font(.title2)
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                        
                        // Link
                        Button {
                            linkInput = ""
                            showLinkAlert = true
                        } label: {
                            Image(systemName: "link")
                                .font(.title2)
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                        
                        Spacer()
                    }
                    .padding()
                    .background(themeManager.colors.cardBackground)
                    .overlay(Rectangle().frame(height: 1).foregroundColor(themeManager.colors.borderColor), alignment: .top)
                }
            }
            .navigationTitle("Create Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        guard vm.canPost else { return }
                        vm.post { newPost in
                            onPostCreated?(newPost)
                            dismiss()
                        }
                    }
                    .disabled(!vm.canPost || vm.isPosting)
                    .fontWeight(.semibold)
                    .foregroundColor((!vm.canPost || vm.isPosting) ? themeManager.colors.textMuted : themeManager.colors.accentBlue)
                }
            }
            .alert("Add Link", isPresented: $showLinkAlert) {
                TextField("URL", text: $linkInput)
                Button("Cancel", role: .cancel) { }
                Button("Add") {
                    if !linkInput.isEmpty {
                        vm.attachmentUrl = linkInput
                    }
                }
            }
            .sheet(isPresented: $showDocumentPicker) {
                DocumentPicker { url in
                    vm.attachmentUrl = url.lastPathComponent
                }
            }
            .alert("Error", isPresented: Binding<Bool>(
                get: { vm.errorMessage != nil },
                set: { _ in vm.errorMessage = nil }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(vm.errorMessage ?? "Unknown error")
            }
        }
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: DocumentPicker
        
        init(_ parent: DocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first {
                parent.onPick(url)
            }
        }
    }
}
