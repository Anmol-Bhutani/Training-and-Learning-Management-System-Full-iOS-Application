import SwiftUI

/// Add User Form for creating new users
struct AdminAddUserView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = AdminAddUserViewModel()
    
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var selectedRole = "Learner"
    @State private var department = ""
    
    var onUserAdded: (() -> Void)? = nil
    
    let roles = ["Learner", "Educator", "Admin"]
    
    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // User Information Section
                        VStack(alignment: .leading, spacing: 20) {
                            Text("USER INFORMATION")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundColor(themeManager.colors.textSecondary)
                                .padding(.horizontal, 4)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("First Name")
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                    TextField("John", text: $firstName)
                                        .padding()
                                        .background(themeManager.colors.inputBackground)
                                        .cornerRadius(12)
                                        .foregroundColor(themeManager.colors.textPrimary)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Last Name (Optional)")
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                    TextField("Doe", text: $lastName)
                                        .padding()
                                        .background(themeManager.colors.inputBackground)
                                        .cornerRadius(12)
                                        .foregroundColor(themeManager.colors.textPrimary)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Email Address")
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                    TextField("learner@example.com", text: $email)
                                        .foregroundColor(themeManager.colors.textMuted)
                                        .keyboardType(.emailAddress)
                                        .autocapitalization(.none)
                                        .padding()
                                        .background(themeManager.colors.inputBackground)
                                        .cornerRadius(12)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                }
                            }
                        }
                        .padding(20)
                        .background(themeManager.colors.cardBackground.opacity(0.6))
                        .cornerRadius(20)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(themeManager.colors.borderColor, lineWidth: 1))
                        
                        // Role & Department Section
                        VStack(alignment: .leading, spacing: 20) {
                            Text("ROLE & DEPARTMENT")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundColor(themeManager.colors.textSecondary)
                                .padding(.horizontal, 4)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Role")
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                    Picker("Role", selection: $selectedRole) {
                                        ForEach(roles, id: \.self) { role in
                                            Text(role).tag(role)
                                        }
                                    }
                                    .pickerStyle(MenuPickerStyle())
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 12)
                                    .background(themeManager.colors.inputBackground)
                                    .cornerRadius(12)
                                    .foregroundColor(themeManager.colors.textPrimary)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Department")
                                        .font(.system(.subheadline, design: .rounded))
                                        .foregroundColor(themeManager.colors.textSecondary)
                                    
                                    Menu {
                                        Button {
                                            department = ""
                                        } label: {
                                            HStack {
                                                Text("None")
                                                if department.isEmpty {
                                                    Image(systemName: "checkmark")
                                                }
                                            }
                                        }
                                        
                                        ForEach(Department.allCases) { dept in
                                            Button {
                                                department = dept.rawValue
                                            } label: {
                                                HStack {
                                                    Text(dept.rawValue)
                                                    if department == dept.rawValue {
                                                        Image(systemName: "checkmark")
                                                    }
                                                }
                                            }
                                        }
                                    } label: {
                                        HStack {
                                            Text(department.isEmpty ? "Select Department (Optional)" : department)
                                                .foregroundColor(department.isEmpty ? themeManager.colors.textSecondary : themeManager.colors.textPrimary)
                                            Spacer()
                                            Image(systemName: "chevron.down")
                                                .foregroundColor(themeManager.colors.textSecondary)
                                                .font(.caption)
                                        }
                                        .padding()
                                        .background(themeManager.colors.inputBackground)
                                        .cornerRadius(12)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(themeManager.colors.borderColor, lineWidth: 1))
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(themeManager.colors.cardBackground.opacity(0.6))
                        .cornerRadius(20)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(themeManager.colors.borderColor, lineWidth: 1))
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .foregroundColor(themeManager.colors.statusDanger)
                                .font(.system(.caption, design: .rounded))
                                .multilineTextAlignment(.center)
                                .padding(.top, 8)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Add New User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(themeManager.colors.textSecondary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await createUser() }
                    } label: {
                        if viewModel.isCreating {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Create")
                                .fontWeight(.bold)
                                .foregroundColor(
                                    isFormValid && !viewModel.isCreating
                                    ? themeManager.colors.accentBlue
                                    : themeManager.colors.textMuted
                                )
                        }
                    }
                    .disabled(!isFormValid || viewModel.isCreating)
                    .opacity(isFormValid && !viewModel.isCreating ? 1.0 : 0.5)
                }
            }
        }
        .onAppear {
            print("➕ AdminAddUserView: Add user form appeared")
        }
    }
    
    var isFormValid: Bool {
        let trimmedFirstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        return !trimmedFirstName.isEmpty &&
               !trimmedEmail.isEmpty &&
               trimmedEmail.contains("@") &&
               trimmedEmail.contains(".")
    }
    
    func createUser() async {
        print("➕ AdminAddUserView: Creating user: \(firstName) \(lastName) (\(selectedRole))")
        
        let success = await viewModel.createUser(
            firstName: firstName,
            lastName: lastName.isEmpty ? nil : lastName,  // Pass nil if empty
            email: email,
            role: selectedRole,
            department: department.isEmpty ? nil : department
        )
        
        if success {
            print("✅ AdminAddUserView: User created successfully")
            onUserAdded?()
            presentationMode.wrappedValue.dismiss()
        } else {
            print("❌ AdminAddUserView: Failed to create user")
        }
    }
}
