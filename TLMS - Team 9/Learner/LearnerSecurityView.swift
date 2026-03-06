
import SwiftUI

struct LearnerSecurityView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var securitySettings: UserSecuritySettings?
    @State private var isInitialLoad = true
    @State private var isLoadingSettings = true
    
    let timeoutOptions = ["5 minutes", "15 minutes", "30 minutes", "1 hour"]
    
    var body: some View {
        ZStack {
            themeManager.colors.dashboardBackground
                .ignoresSafeArea()
            
            List {
                Section(header: Text("Authentication").foregroundColor(themeManager.colors.textSecondary)) {
                    if isLoadingSettings {
                        ProgressView()
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else if let settings = Binding($securitySettings) {
                        Toggle(isOn: settings.two_factor_enabled) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: "lock.shield.fill")
                                        .foregroundColor(.green)
                                    Text("Two-Factor Authentication")
                                }
                                Text("Extra security layer for your account")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                        }
                        .tint(themeManager.colors.accentBlue)
                        .onChange(of: securitySettings?.two_factor_enabled) { _ in saveSettings() }
                        
                        NavigationLink(destination: ChangePasswordView().environmentObject(themeManager)) {
                            HStack {
                                Label("Change Password", systemImage: "key.fill")
                                    .foregroundColor(themeManager.colors.textPrimary)
                                Spacer()
                            }
                        }
                    }
                }
                .listRowBackground(themeManager.colors.cardBackground)
                
                Section(header: Text("Session Management").foregroundColor(themeManager.colors.textSecondary)) {
                    if !isLoadingSettings, let settings = Binding($securitySettings) {
                        Picker("Session Timeout", selection: settings.session_timeout) {
                            ForEach(timeoutOptions, id: \.self) { option in
                                Text(option).tag(option)
                            }
                        }
                        .foregroundColor(themeManager.colors.textPrimary)
                        .onChange(of: securitySettings?.session_timeout) { _ in saveSettings() }
                        
                        Toggle(isOn: settings.login_alerts_enabled) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Login Alerts")
                                Text("Get notified of new sign-ins")
                                    .font(.caption)
                                    .foregroundColor(themeManager.colors.textSecondary)
                            }
                        }
                        .tint(themeManager.colors.accentBlue)
                        .onChange(of: securitySettings?.login_alerts_enabled) { _ in saveSettings() }
                    }
                }
                .listRowBackground(themeManager.colors.cardBackground)
                
                Section(header: Text("Account Activity").foregroundColor(themeManager.colors.textSecondary)) {
                    HStack {
                        Label("Last Login", systemImage: "clock")
                        Spacer()
                        if let lastLogin = securitySettings?.last_login {
                            HStack(spacing: 4) {
                                Text(lastLogin, style: .date)
                                Text(lastLogin, style: .time)
                            }
                            .font(.caption)
                            .foregroundColor(themeManager.colors.textSecondary)
                        } else {
                            Text("Not available")
                                .font(.caption)
                                .foregroundColor(themeManager.colors.textSecondary)
                        }
                    }
                }
                .listRowBackground(themeManager.colors.cardBackground)
                
                // Location Settings
                LocationSettingsSection()
                    .environmentObject(themeManager)
            }
            .listStyle(InsetGroupedListStyle())
            .scrollContentBackground(.hidden)
            .foregroundColor(themeManager.colors.textPrimary)
        }
        .navigationTitle("Security & Access")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            print("🔒 LearnerSecurityView: Security settings appeared")
            guard isInitialLoad else { return }
            
            Task {
                do {
                    isLoadingSettings = true
                    let userID = try await AuthService.shared.currentUserID()
                    securitySettings = try await ProfileService.shared.fetchSecuritySettings(userID: userID)
                    
                    print("✅ Security settings loaded")
                    
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    isInitialLoad = false
                    isLoadingSettings = false
                } catch {
                    print("❌ Failed to load security settings")
                    dump(error)
                    isLoadingSettings = false
                }
            }
        }
    }
    
    private func saveSettings() {
        guard !isInitialLoad, let settings = securitySettings else { return }
        
        Task {
            do {
                try await ProfileService.shared.updateSecuritySettings(settings: settings)
                print("✅ Security settings updated in DB")
            } catch {
                print("❌ Failed to update security settings")
                dump(error)
            }
        }
    }
}

#Preview {
    NavigationStack {
        LearnerSecurityView()
    }
}
