//
//  GroupSettingsView.swift
//  TLMS - Team 9
//
//  Created by Automation on 14/01/26.
//

import SwiftUI
import PhotosUI

struct GroupSettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: GroupDetailViewModel
    
    @State private var name: String = ""
    @State private var description: String = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // MARK: - Image Picker
                        VStack(spacing: 12) {
                            if let selectedImage {
                                Image(uiImage: selectedImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(themeManager.colors.accentBlue, lineWidth: 2))
                            } else if let urlString = viewModel.group.avatarUrl, let url = URL(string: urlString) {
                                AsyncImage(url: url) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    themeManager.colors.textMuted.opacity(0.3)
                                }
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                            } else {
                                Circle()
                                    .fill(themeManager.colors.accentBlue.opacity(0.1))
                                    .frame(width: 120, height: 120)
                                    .overlay {
                                        Image(systemName: "camera.fill")
                                            .font(.largeTitle)
                                            .foregroundColor(themeManager.colors.accentBlue)
                                    }
                            }
                            
                            PhotosPicker(selection: $selectedItem, matching: .images) {
                                Text("Change Photo")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(themeManager.colors.accentBlue)
                            }
                        }
                        .padding(.top, 24)
                        
                        // MARK: - Form Fields
                        VStack(alignment: .leading, spacing: 20) {
                            // Name
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Group Name")
                                    .font(.headline)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                
                                TextField("Enter group name", text: $name)
                                    .padding()
                                    .background(themeManager.colors.inputBackground)
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                    .foregroundColor(themeManager.colors.textPrimary)
                            }
                            
                            // Description
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Group Description")
                                    .font(.headline)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                
                                TextField("Enter description...", text: $description, axis: .vertical)
                                    .lineLimit(3...6)
                                    .padding()
                                    .background(themeManager.colors.inputBackground)
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                    .foregroundColor(themeManager.colors.textPrimary)
                            }
                        }
                        .padding(.horizontal)
                        
                        // MARK: - Save Button
                        Button {
                            saveChanges()
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Save Changes")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: 50)
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(25)
                        .padding(.horizontal)
                        .disabled(isSaving)
                        
                    }
                }
            }
            .navigationTitle("Group Settings")
            .navigationBarTitleDisplayMode(.inline)
            // Cancel button removed as per user request
            .onChange(of: selectedItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        selectedImage = uiImage
                    }
                }
            }
            .onAppear {
                name = viewModel.group.name
                description = viewModel.group.description ?? ""
            }
            .alert("Error", isPresented: Binding<Bool>(
                get: { errorMessage != nil },
                set: { _ in errorMessage = nil }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Unknown error")
            }
        }
    }
    
    private func saveChanges() {
        guard !name.isEmpty else { return }
        isSaving = true
        Task {
            await viewModel.updateGroup(name: name, description: description, image: selectedImage)
            isSaving = false
            if viewModel.errorMessage == nil {
                dismiss()
            } else {
                errorMessage = viewModel.errorMessage
            }
        }
    }
}
