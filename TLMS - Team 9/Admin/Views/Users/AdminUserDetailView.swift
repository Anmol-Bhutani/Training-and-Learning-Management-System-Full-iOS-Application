import SwiftUI
import Combine
import Supabase

/// User Detail View for viewing and managing individual users
struct AdminUserDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.presentationMode) var presentationMode
    let user: AdminUserModel
    @ObservedObject var viewModel: AdminUsersViewModel
    
    @State private var isAccountActive: Bool
    @State private var showSuspendAlert = false
    @State private var showEditSheet = false

    
    init(user: AdminUserModel, viewModel: AdminUsersViewModel) {
        self.user = user
        self.viewModel = viewModel
        _isAccountActive = State(initialValue: user.isActive)
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Avatar Image - Separate
                    ZStack {
                        Circle()
                            .fill(themeManager.colors.accentBlue.opacity(0.12))
                            .frame(width: 100, height: 100)
                        Text(String(user.name.prefix(1)))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundColor(themeManager.colors.accentBlue)
                    }
                    .padding(.top, 24)
                    
                    // User Info Section - Merged
                    VStack(spacing: 0) {
                        // Name
                        HStack(spacing: 8) {
                            Text("Name:")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                            Text(user.name)
                                .font(.system(.body, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        .padding(.bottom, 12)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // Role
                        HStack(spacing: 8) {
                            Text("Role:")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                            Text(user.role.uppercased())
                                .font(.system(.body, design: .rounded).weight(.medium))
                                .foregroundColor(themeManager.colors.accentBlue)
                        }
                        .padding(.vertical, 12)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // Account Status
                        HStack(spacing: 8) {
                            Text("Status:")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(isAccountActive ? themeManager.colors.statusSuccess : themeManager.colors.statusDanger)
                                    .frame(width: 8, height: 8)
                                Text(isAccountActive ? "Active Account" : "Suspended Account")
                                    .font(.system(.body, design: .rounded))
                                    .foregroundColor(isAccountActive ? themeManager.colors.statusSuccess : themeManager.colors.statusDanger)
                            }
                        }
                        .padding(.vertical, 12)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // Email
                        HStack(spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "envelope.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                Text("Email")
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            Spacer()
                            Text(user.email)
                                .font(.system(.body, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 12)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // User ID
                        HStack(spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "building.2.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                Text("Department")
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            Spacer()
                            Text(user.department ?? "N/A")
                                .font(.system(.body, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        .padding(.vertical, 12)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // Joined Date
                        HStack(spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 14))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                Text("Joined")
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            Spacer()
                            Text("Jan 12, 2026")
                                .font(.system(.body, design: .rounded))
                                .foregroundColor(themeManager.colors.textPrimary)
                        }
                        .padding(.top, 12)
                    }
                    .padding(20)
                    .background(themeManager.colors.cardBackground)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(themeManager.colors.borderColor, lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .padding(.top, 24)
                    
                    Spacer(minLength: 40)
                    
                    // Buttons
                    VStack(spacing: 16) {
                        Button(action: {
                            showSuspendAlert = true
                        }) {
                            Text(isAccountActive ? "Suspend User" : "Reactivate User")
                                .font(.system(.headline, design: .rounded))
                                .foregroundColor(isAccountActive ? themeManager.colors.statusWarning : .white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(isAccountActive ? themeManager.colors.statusWarning.opacity(0.12) : themeManager.colors.statusSuccess)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isAccountActive ? themeManager.colors.statusWarning.opacity(0.3) : Color.clear, lineWidth: 1)
                                )
                        }
                        
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showEditSheet = true
                }) {
                    Text("Edit")
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditUserView(
                viewModel: EditUserViewModel(user: user, allUsers: viewModel.users),
                onSave: { updatedUser in
                    // Update user in the shared users list (mock update)
                    if let idx = viewModel.users.firstIndex(where: { $0.id == updatedUser.id }) {
                        viewModel.users[idx] = updatedUser
                    }
                    // MARK: - Backend integration for saving user will go here in future
                }
            )
        }

        .alert(isPresented: $showSuspendAlert) {
            if isAccountActive {
                return Alert(
                    title: Text("Suspend User"),
                    message: Text("Are you sure? This user will lose access immediately."),
                    primaryButton: .destructive(Text("Suspend"), action: {
                        Task {
                            let success = await viewModel.suspendUser(id: user.id)
                            if success {
                                isAccountActive = false
                            }
                        }
                    }),
                    secondaryButton: .cancel()
                )
            } else {
                return Alert(
                    title: Text("Reactivate User"),
                    message: Text("Restore access for this user?"),
                    primaryButton: .default(Text("Reactivate"), action: {
                        Task {
                            let success = await viewModel.reactivateUser(id: user.id)
                            if success {
                                isAccountActive = true
                            }
                        }
                    }),
                    secondaryButton: .cancel()
                )
            }
        }
        .onAppear {
            print("👤 AdminUserDetailView: Viewing user: \(user.name) (\(user.role))")
        }
    }
}
