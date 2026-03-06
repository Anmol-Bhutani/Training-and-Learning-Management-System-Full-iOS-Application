import SwiftUI


struct AdminProfileView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var authService: AuthService
    @State private var showLogoutAlert = false
    
    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                List {
                    Section {
                        HStack(spacing: 16) {
                            if let avatarUrl = authService.currentUserAvatarUrl, let url = URL(string: avatarUrl) {
                                AsyncImage(url: url) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    ProgressView()
                                        .tint(themeManager.colors.accentBlue)
                                }
                                .frame(width: 65, height: 65)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 65, height: 65)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(authService.currentUserFullName.isEmpty ? "Admin User" : authService.currentUserFullName)
                                    .font(.system(.headline, design: .rounded))
                                    .foregroundColor(themeManager.colors.textPrimary)
                                Text(authService.currentUserRole.uppercased())
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(themeManager.colors.statusDanger.opacity(0.12))
                                    .foregroundColor(themeManager.colors.statusDanger)
                                    .cornerRadius(6)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    Section(header: Text("Settings").foregroundColor(themeManager.colors.textSecondary)) {
                        NavigationLink(destination: AdminNotificationSettingsView().environmentObject(themeManager)) {
                            Label("Notifications", systemImage: "bell.fill")
                        }
                        .listRowSeparator(.hidden)
                        
                        NavigationLink(destination: ThemeSelectionView().environmentObject(themeManager)) {
                            Label("Accessibility & Theme", systemImage: "paintbrush.fill")
                        }
                        .listRowSeparator(.hidden)

                        NavigationLink(destination: AdminSecurityView().environmentObject(themeManager)) {
                            Label("Security & Access", systemImage: "lock.fill")
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    .listRowSeparatorTint(themeManager.colors.borderColor)
                    .foregroundColor(themeManager.colors.textPrimary)
                    
                    Section {
                        Button(action: {
                            showLogoutAlert = true
                        }) {
                            HStack {
                                Label("Log Out", systemImage: "power")
                                    .foregroundColor(themeManager.colors.statusDanger)
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    Section {
                        HStack {
                            Text("Version")
                                .foregroundColor(themeManager.colors.textPrimary)
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                }
                .listStyle(InsetGroupedListStyle())
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("Profile")
            .alert("Log Out", isPresented: $showLogoutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Log Out", role: .destructive) {
                    print("🚪 AdminProfileView: Admin logging out")
                    Task {
                        await authService.logout()
                    }
                }
            } message: {
                Text("Are you sure you want to log out?")
            }
            .onAppear {
                print("👤 AdminProfileView: Profile screen appeared")
            }
            .toolbar(.visible, for: .tabBar)
        }
    }
}
