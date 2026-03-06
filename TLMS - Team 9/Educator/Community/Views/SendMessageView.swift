//
//  SendMessageView.swift
//  TLMS - Team 9
//
//  Created by Automation on 14/01/26.
//

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct SendMessageView: View {
    let member: Member
    @Environment(\.dismiss) var dismiss
    @State private var messageText = ""
    @State private var showImagePicker = false
    @State private var showDocumentPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var attachedImageName: String?
    @State private var attachedFileName: String?
    @FocusState private var isTextFieldFocused: Bool
    
    private var avatarColor: Color {
        switch member.avatarColor {
        case "orange": return .orange
        case "brown": return .brown
        case "gray": return .gray
        case "green": return .green
        case "yellow": return .yellow
        default: return .blue
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Recipient Header
                VStack(spacing: 12) {
                    Image(systemName: member.avatarSystemName)
                        .font(.system(size: 50))
                        .foregroundColor(avatarColor)
                        .frame(width: 80, height: 80)
                        .background(avatarColor.opacity(0.15))
                        .clipShape(Circle())
                    
                    VStack(spacing: 4) {
                        Text(member.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                    }
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemBackground))
                
                Divider()
                
                // Message Input Area
                VStack(spacing: 0) {
                    TextEditor(text: $messageText)
                        .font(.body)
                        .padding(12)
                        .frame(minHeight: 150)
                        .focused($isTextFieldFocused)
                        .scrollContentBackground(.hidden) // Fix for dark mode
                    
                    // Attachment Preview
                    if attachedImageName != nil || attachedFileName != nil {
                        VStack(spacing: 8) {
                            Divider()
                            
                            HStack(spacing: 12) {
                                if let imageName = attachedImageName {
                                    HStack(spacing: 8) {
                                        Image(systemName: "photo.fill")
                                            .foregroundColor(.blue)
                                        Text(imageName)
                                            .font(.caption)
                                            .foregroundColor(.primary)
                                        
                                        Button {
                                            attachedImageName = nil
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(8)
                                }
                                
                                if let fileName = attachedFileName {
                                    HStack(spacing: 8) {
                                        Image(systemName: "doc.fill")
                                            .foregroundColor(.blue)
                                        Text(fileName)
                                            .font(.caption)
                                            .foregroundColor(.primary)
                                        
                                        Button {
                                            attachedFileName = nil
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(8)
                                }
                                
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.bottom, 8)
                        }
                    }
                    
                    Spacer()
                }
                
                // Bottom Toolbar
                VStack(spacing: 0) {
                    Divider()
                    
                    HStack(spacing: 16) {
                        Button {
                            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                            impactFeedback.impactOccurred()
                            showImagePicker = true
                        } label: {
                            Image(systemName: "photo")
                                .font(.title3)
                                .foregroundColor(.blue)
                                .frame(width: 44, height: 44)
                        }
                        
                        Button {
                            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                            impactFeedback.impactOccurred()
                            showDocumentPicker = true
                        } label: {
                            Image(systemName: "paperclip")
                                .font(.title3)
                                .foregroundColor(.blue)
                                .frame(width: 44, height: 44)
                        }
                        
                        Spacer()
                        
                        Button {
                            sendMessage()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "paperplane.fill")
                                Text("Send")
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.gray : Color.blue)
                            .cornerRadius(20)
                        }
                        .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground))
                }
            }
            .navigationTitle("New Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    isTextFieldFocused = true
                }
            }
            .photosPicker(isPresented: $showImagePicker, selection: $selectedPhotoItem, matching: .images)
            .onChange(of: selectedPhotoItem) { newItem in
                if newItem != nil {
                    attachedImageName = "image.jpg"
                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                    impactFeedback.impactOccurred()
                }
            }
            .sheet(isPresented: $showDocumentPicker) {
                MessageDocumentPicker { url in
                    attachedFileName = url.lastPathComponent
                    let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                    impactFeedback.impactOccurred()
                }
            }
        }
    }
    
    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        // Success feedback
        let notificationFeedback = UINotificationFeedbackGenerator()
        notificationFeedback.notificationOccurred(.success)
        
        // Dismiss after sending
        dismiss()
    }
}

// MARK: - Message Document Picker
struct MessageDocumentPicker: UIViewControllerRepresentable {
    let onDocumentPicked: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .text, .plainText, .data, .item])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onDocumentPicked: onDocumentPicked)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onDocumentPicked: (URL) -> Void
        
        init(onDocumentPicked: @escaping (URL) -> Void) {
            self.onDocumentPicked = onDocumentPicked
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            onDocumentPicked(url)
        }
    }
}
