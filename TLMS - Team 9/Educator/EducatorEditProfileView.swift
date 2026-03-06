
import SwiftUI
import PhotosUI

struct EducatorEditProfileView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = EducatorEditProfileViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            if viewModel.isLoading {
                ProgressView()
                    .tint(themeManager.colors.textPrimary)
            } else {
                VStack(spacing: 0) {
                    headerView
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            avatarSection
                            personalInfoSection
                            educatorInfoSection
                        }
                        .padding(20)
                    }
                }
            }
        }
        .task {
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
        .background(themeManager.colors.cardBackground)
    }
    
    // MARK: - Avatar
    private var avatarSection: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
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
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(colors: [themeManager.colors.accentBlue, themeManager.colors.accentBlue.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                Text(getInitials(firstName: viewModel.firstName, lastName: viewModel.lastName))
                                    .font(.system(size: 36, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        @unknown default:
                            Circle().fill(themeManager.colors.textMuted.opacity(0.3))
                        }
                    }
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                }
                
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(themeManager.colors.accentBlue)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(themeManager.colors.cardBackground, lineWidth: 3))
                }
                .onChange(of: selectedPhotoItem) { newItem in
                    Task { await viewModel.uploadAvatar(from: newItem) }
                }
            }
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
                CustomTextField(icon: "person.fill", title: "First Name", text: $viewModel.firstName)
                    .environmentObject(themeManager)
                    .onChange(of: viewModel.firstName) { newValue in
                        // Only allow letters
                        let filtered = newValue.filter { $0.isLetter }
                        if filtered != newValue {
                            viewModel.firstName = filtered
                        }
                    }
                
                CustomTextField(icon: "person.fill", title: "Last Name (Optional)", text: $viewModel.lastName)
                    .environmentObject(themeManager)
                    .onChange(of: viewModel.lastName) { newValue in
                        // Only allow letters
                        let filtered = newValue.filter { $0.isLetter }
                        if filtered != newValue {
                            viewModel.lastName = filtered
                        }
                    }
                
                CustomTextField(icon: "envelope.fill", title: "Email Address", text: $viewModel.email, isReadOnly: true)
                    .environmentObject(themeManager)
                
                CustomTextField(icon: "phone.fill", title: "Phone Number", text: $viewModel.phone)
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
    
    // MARK: - Educator Info
    private var educatorInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("EDUCATOR INFO")
                .font(.caption.bold())
                .foregroundColor(themeManager.colors.textSecondary)
                .tracking(1)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Department")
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
                            TextField("Department", text: $viewModel.department)
                                .foregroundColor(themeManager.colors.textPrimary)
                                .disabled(true)
                            Image(systemName: "chevron.down")
                                .foregroundColor(themeManager.colors.textSecondary)
                                .font(.caption)
                        }
                        .padding()
                        .background(themeManager.colors.inputBackground)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Bio")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    TextEditor(text: $viewModel.bio)
                        .frame(height: 100)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(themeManager.colors.inputBackground)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
                }
            }
        }
    }
    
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
                        Image(systemName: "lock.fill").font(.caption).foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .padding()
                .background(themeManager.colors.inputBackground)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(themeManager.colors.borderColor, lineWidth: 1))
                .opacity(isReadOnly ? 0.6 : 1.0)
            }
        }
    }
    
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
