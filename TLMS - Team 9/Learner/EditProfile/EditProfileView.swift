//
//  EditProfileView.swift
//  TLMS - Team 9
//
//  Created by Akshit Goyal on 10/01/26.
//

import Foundation
import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = EditProfileViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    var body: some View {
        ZStack {
            themeManager.colors.dashboardBackground
                .ignoresSafeArea()
            
            if viewModel.isLoading {
                ProgressView()
                    .tint(themeManager.colors.accentBlue)
            } else {
                VStack(spacing: 0) {
                    headerView
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            avatarSection
                            personalInfoSection
                            academicInfoSection
                        }
                        .padding(20)
                    }
                }
            }
        }
        .task {
            // Ensure fresh data on appear
            await viewModel.fetchProfile()
        }
        .onChange(of: viewModel.saveSuccess) { success in
            if success {
                dismiss()
            }
        }
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        HStack {
            Button("Cancel") {
                dismiss()
            }
            .foregroundColor(themeManager.colors.textSecondary)
            
            Spacer()
            
            Text("Edit Profile")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Button("Save") {
                viewModel.saveProfile()
            }
            .fontWeight(.bold)
            .foregroundColor(
                viewModel.hasChanges && viewModel.isValid
                ? themeManager.colors.accentBlue
                : themeManager.colors.textSecondary.opacity(0.5)
            )
            .disabled(!viewModel.hasChanges || !viewModel.isValid)
        }
        .padding()
        .background(themeManager.colors.backgroundAlt)
    }
    
    // MARK: - Avatar
    
    private var avatarSection: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                // Show pending avatar if available, otherwise show existing
                if let pendingImage = viewModel.pendingAvatarImage {
                    Image(uiImage: pendingImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                } else {
                    AsyncImage(url: URL(string: viewModel.avatarUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure, .empty:
                            // Show initials when no avatar
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [themeManager.colors.accentBlue, themeManager.colors.accentBlue.opacity(0.7)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                
                                Text(getInitials(firstName: viewModel.firstName, lastName: viewModel.lastName))
                                    .font(.system(size: 36, weight: .semibold))
                                    .foregroundColor(themeManager.colors.textPrimary)
                            }
                        @unknown default:
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                        }
                    }
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                }
                
                Circle()
                    .stroke(themeManager.colors.backgroundAlt, lineWidth: 4)
                    .frame(width: 100, height: 100)
                
                PhotosPicker(
                    selection: $selectedPhotoItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(themeManager.colors.accentBlue)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(themeManager.colors.backgroundAlt, lineWidth: 3)
                        )
                }
                .onChange(of: selectedPhotoItem) { newItem in
                    Task {
                        await viewModel.uploadAvatar(from: newItem)
                    }
                }
            }
            
            Button("Change Profile Picture") {
                // TODO: Image picker
            }
            .font(.caption)
            .foregroundColor(themeManager.colors.accentBlue)
        }
    }
    
    // MARK: - Personal Info
    
    private var personalInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("PERSONAL INFO")
                .font(.caption.bold())
                .foregroundColor(themeManager.colors.textSecondary)
                .tracking(1)
            
            VStack(spacing: 16) {
                CustomTextField(
                    icon: "person.fill",
                    title: "First Name",
                    text: $viewModel.firstName
                )
                .environmentObject(themeManager)
                .onChange(of: viewModel.firstName) { newValue in
                    // Only allow letters
                    let filtered = newValue.filter { $0.isLetter }
                    if filtered != newValue {
                        viewModel.firstName = filtered
                    }
                }
                
                CustomTextField(
                    icon: "person.fill",
                    title: "Last Name (Optional)",
                    text: $viewModel.lastName
                )
                .environmentObject(themeManager)
                .onChange(of: viewModel.lastName) { newValue in
                    // Only allow letters
                    let filtered = newValue.filter { $0.isLetter }
                    if filtered != newValue {
                        viewModel.lastName = filtered
                    }
                }
                
                CustomTextField(
                    icon: "envelope.fill",
                    title: "Email Address",
                    text: $viewModel.email,
                    isReadOnly: true
                )
                .environmentObject(themeManager)
                .disabled(true) // Extra safety barrier
                .keyboardType(.emailAddress)
                
                
                CustomTextField(
                    icon: "phone.fill",
                    title: "Phone Number",
                    text: $viewModel.phone
                )
                .environmentObject(themeManager)
                .keyboardType(.phonePad)
                .onChange(of: viewModel.phone) { newValue in
                    // Only allow digits, +, -, and spaces
                    let filtered = newValue.filter { $0.isNumber || $0 == "+" || $0 == "-" || $0 == " " }
                    if filtered != newValue {
                        viewModel.phone = filtered
                    }
                }
            }
        }
    }
    
    // MARK: - Academic Info
    
    private var academicInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("ACADEMIC INFO")
                .font(.caption.bold())
                .foregroundColor(themeManager.colors.textSecondary)
                .tracking(1)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Major / Department")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                Menu {
                    ForEach(Department.allCases) { dept in
                        Button {
                            viewModel.department = dept.rawValue
                        } label: {
                            HStack {
                                Text(dept.rawValue)
                                if viewModel.department == dept.rawValue {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "graduationcap.fill")
                            .foregroundColor(themeManager.colors.textSecondary)
                            .frame(width: 24)
                        
                        Text(viewModel.department.isEmpty ? "Select Department" : viewModel.department)
                            .foregroundColor(viewModel.department.isEmpty ? themeManager.colors.textSecondary.opacity(0.7) : themeManager.colors.textPrimary)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down")
                            .foregroundColor(themeManager.colors.textSecondary)
                            .font(.caption)
                    }
                    .padding()
                    .background(themeManager.colors.textPrimary.opacity(0.05))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(themeManager.colors.borderColor, lineWidth: 1)
                    )
                }
            }
        }
    }
    
    // MARK: - Custom Text Field
    
    struct CustomTextField: View {
        @EnvironmentObject var themeManager: ThemeManager
        let icon: String
        let title: String
        @Binding var text: String
        var isReadOnly: Bool = false
        
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
                
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .frame(width: 24)
                    
                    TextField(title, text: $text)
                        .foregroundColor(themeManager.colors.textPrimary)
                    if isReadOnly {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .padding()
                .opacity(isReadOnly ? 0.6 : 1.0)
                .background(themeManager.colors.textPrimary.opacity(0.05))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func getInitials(firstName: String, lastName: String) -> String {
        let first = firstName.prefix(1).uppercased()
        let last = lastName.prefix(1).uppercased()
        
        if !first.isEmpty && !last.isEmpty {
            return first + last
        } else if !first.isEmpty {
            return String(firstName.prefix(2)).uppercased()
        } else if !last.isEmpty {
            return String(lastName.prefix(2)).uppercased()
        }
        return "U"
    }
}
