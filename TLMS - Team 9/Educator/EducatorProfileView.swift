

import SwiftUI

struct EducatorProfileView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = EducatorProfileViewModel()
    @State private var showingEditProfile = false
    @State private var showLogoutConfirmation = false

    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()

            if viewModel.isLoading && viewModel.profile == nil {
                ProgressView()
                    .tint(themeManager.colors.textPrimary)
                    .scaleEffect(1.5)
            } else if let profile = viewModel.profile {
                List {
                    // Profile Header Section
                    Section {
                        HStack(spacing: 16) {
                            // Avatar
                            AsyncImage(url: URL(string: profile.user.avatarUrl)) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                case .failure, .empty:
                                    Circle()
                                        .fill(LinearGradient(colors: [themeManager.colors.accentBlue, themeManager.colors.accentPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .overlay(
                                            Text(getInitials(from: profile.user.name))
                                                .font(.headline)
                                                .foregroundColor(.white)
                                                .bold()
                                        )
                                @unknown default:
                                    Circle().fill(themeManager.colors.textMuted)
                                }
                            }
                            .frame(width: 65, height: 65)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(themeManager.colors.borderColor, lineWidth: 1))
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(profile.user.name)
                                    .font(.system(.headline, design: .rounded))
                                    .foregroundColor(themeManager.colors.textPrimary)
                                
                                Text("EDUCATOR")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(themeManager.colors.accentPurple.opacity(0.12))
                                    .foregroundColor(themeManager.colors.accentPurple)
                                    .cornerRadius(6)
                            }
                        }
                        .padding(.vertical, 10)
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    // About Me Section
                    Section(header: Text("About Me").foregroundColor(themeManager.colors.textSecondary)) {
                        Text(profile.bio)
                            .font(.system(size: 15))
                            .foregroundColor(themeManager.colors.textPrimary)
                            .padding(.vertical, 8)
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    // Stats Section
                    Section {
                        HStack(spacing: 0) {
                            StatItem(value: "\(profile.stats.courses)", label: "Courses")
                            Divider().background(themeManager.colors.borderColor).padding(.vertical, 10)
                            StatItem(value: "\(profile.stats.learners)", label: "Learners")
                            Divider().background(themeManager.colors.borderColor).padding(.vertical, 10)
                            StatItem(value: String(format: "%.1f", profile.stats.rating), label: "Rating")
                        }
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    
                    // Settings Section
                    Section(header: Text("Settings").foregroundColor(themeManager.colors.textSecondary)) {
                        NavigationLink(destination: ThemeSelectionView().environmentObject(themeManager)) {
                            Label("Accessibility & Theme", systemImage: "paintbrush.fill")
                        }

                        NavigationLink(destination: EducatorSecurityView().environmentObject(themeManager)) {
                            Label("Security & Access", systemImage: "lock.fill")
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                    .foregroundColor(themeManager.colors.textPrimary)
                    
                    // Logout Section
                    Section {
                        Button(action: {
                            showLogoutConfirmation = true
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
                    
                    // Version Section
                    Section {
                        HStack {
                            Text("Version")
                                .foregroundColor(themeManager.colors.textPrimary)
                            Spacer()
                            Text("\(profile.appInfo.version) (\(profile.appInfo.build))")
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                    .listRowBackground(themeManager.colors.cardBackground)
                }
                .listStyle(InsetGroupedListStyle())
                .scrollContentBackground(.hidden)
                .navigationTitle("Profile")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Edit") {
                            showingEditProfile = true
                        }
                        .foregroundColor(themeManager.colors.accentBlue)
                        .font(.system(size: 16, weight: .semibold))
                    }
                }
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(themeManager.colors.statusDanger)
                    Text(error)
                        .foregroundColor(themeManager.colors.textPrimary)
                    Button("Retry") { viewModel.fetchProfile() }
                }
            }
        }
        .onAppear {
            viewModel.fetchProfile()
        }
        .alert("Log Out?", isPresented: $showLogoutConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) {
                viewModel.logOut()
            }
        } message: {
            Text("Are you sure you want to log out?")
        }
        .fullScreenCover(isPresented: $showingEditProfile, onDismiss: {
            viewModel.fetchProfile()
        }) {
            EducatorEditProfileView()
                .environmentObject(themeManager)
        }
    }
}

private struct StatItem: View {
    @EnvironmentObject var themeManager: ThemeManager
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(themeManager.colors.accentBlue)
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}
