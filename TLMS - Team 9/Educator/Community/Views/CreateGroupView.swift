//
//  CreateGroupView.swift
//  TLMS - Team 9
//
//  Redesigned by Antigravity AI.
//

import SwiftUI

struct CreateGroupView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var vm: CommunityViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var description = ""
    @State private var selectedCategory = "Technology"
    @State private var selectedDepartment = "Select Department"
    @State private var showImagePicker = false
    @State private var isCreating = false // Prevent multiple submissions
    @State private var showError = false
    @State private var errorText = ""
    
    var isValid: Bool {
        let nameValid = !name.trimmingCharacters(in: .whitespaces).isEmpty
        let descValid = !description.trimmingCharacters(in: .whitespaces).isEmpty
        let deptValid = selectedDepartment != "Select Department"
        
        print("🔍 Validation - Name: \(nameValid), Desc: \(descValid), Dept: \(deptValid), Creating: \(isCreating)")
        
        return nameValid && descValid && deptValid && !isCreating
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Custom Navigation Header
                HStack {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(themeManager.colors.accentBlue)
                    
                    Spacer()
                    
                    Text("Create Group")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Spacer()
                    
                    Button(action: {
                        print("🔵 Create button tapped")
                        print("🔵 isValid: \(isValid)")
                        print("🔵 Name: '\(name)'")
                        print("🔵 Department: '\(selectedDepartment)'")
                        print("🔵 Description: '\(description)'")
                        createCommunity()
                    }) {
                        if isCreating {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: themeManager.colors.accentBlue))
                                .scaleEffect(0.8)
                        } else {
                            Text("Create")
                                .fontWeight(.semibold)
                        }
                    }
                    .disabled(!isValid)
                    .foregroundColor(isValid ? themeManager.colors.accentBlue : Color.gray)
                }
                .padding()
                .background(themeManager.colors.background.opacity(0.8)) // Semi-transparent header
                
                Divider()
                    .background(themeManager.colors.borderColor)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Community Icon
                        Button(action: { showImagePicker = true }) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [AppColors.accentBlue, AppColors.accentBlue.opacity(0.6)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 100, height: 100)
                                
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.top, 20)
                        
                        Text("Add Photo")
                            .font(.subheadline)
                            .foregroundColor(AppColors.textSecondary)
                        
                        // Name Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Group Name")
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textSecondary)
                            
                            TextField("Enter name", text: $name)
                                .padding()
                                .background(themeManager.colors.inputBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                )
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        
                        // Description Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Department")
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textSecondary)
                            
                            Menu {
                                ForEach(Department.allCases) { dept in
                                    Button(dept.rawValue) {
                                        selectedDepartment = dept.rawValue
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(selectedDepartment)
                                        .foregroundColor(selectedDepartment == "Select Department" ? themeManager.colors.textMuted : themeManager.colors.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .foregroundColor(themeManager.colors.textSecondary)
                                }
                                .padding()
                                .background(themeManager.colors.inputBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                )
                                .foregroundColor(.white)
                            }
                            .disabled(isCreating)
                        }
                        
                        // Category Picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About / Description")
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textSecondary)
                            
                            TextField("Describe the purpose", text: $description, axis: .vertical)
                                .lineLimit(4...8)
                                .padding()
                                .background(themeManager.colors.inputBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                )
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        
                        // Create Button (Moved to Header to follow Human Interface Guidelines and remove duplicate)
                        // Original sticky footer was causing layout issues.
                        
                        Spacer(minLength: 20)
                    }
                    .padding()
                } // End ScrollView
            } // End VStack (Root)
            .navigationTitle("New Community")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppColors.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.accentBlue)
                    .disabled(isCreating)
                }
            }
        }
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(isCreating) // Prevent swipe dismiss while creating
        .alert("Error Creating Group", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorText)
        }
    }
    
    private func createCommunity() {
        print("🔵 createCommunity() called")
        
        // Double-check validation
        guard isValid, !isCreating else {
            print("❌ Validation failed - isValid: \(isValid), isCreating: \(isCreating)")
            return
        }
        
        // Validate individual fields
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let trimmedDesc = description.trimmingCharacters(in: .whitespaces)
        
        guard !trimmedName.isEmpty else {
            print("❌ Name is empty")
            errorText = "Please enter a group name"
            showError = true
            return
        }
        
        guard selectedDepartment != "Select Department" else {
            print("❌ Department not selected")
            errorText = "Please select a department"
            showError = true
            return
        }
        
        guard !trimmedDesc.isEmpty else {
            print("❌ Description is empty")
            errorText = "Please enter a description"
            showError = true
            return
        }
        
        print("✅ All validations passed")
        print("📝 Name: '\(trimmedName)'")
        print("📝 Department: '\(selectedDepartment)'")
        print("📝 Description: '\(trimmedDesc)'")
        
        isCreating = true
        
        Task {
            print("🚀 Starting group creation task...")
            await vm.createGroup(
                name: trimmedName,
                category: selectedDepartment,
                description: trimmedDesc
            )
            
            await MainActor.run {
                print("✅ Group creation task completed")
                isCreating = false
                
                // Check if there was an error
                if let error = vm.errorMessage {
                    print("❌ Error from ViewModel: \(error)")
                    errorText = error
                    showError = true
                    vm.errorMessage = nil // Clear the error
                } else {
                    // Success - dismiss the view
                    print("✅ Group created successfully, dismissing view")
                    dismiss()
                }
            }
        }
    }
}

