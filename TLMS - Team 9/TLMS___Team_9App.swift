
import SwiftUI
import Supabase

@main
struct TLMS_Team_9App: App {

    @StateObject private var authService = AuthService.shared
    @StateObject private var themeManager = ThemeManager.shared
    @State private var showResetPassword = false

    init() {
        // Set Navigation Bar appearance for white titles
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = .white
        
        // Set Segmented Control appearance for dark theme
        // Use the standard accent blue color (will be overridden by theme dynamically)
        let accentColor = UIColor(red: 10/255, green: 132/255, blue: 255/255, alpha: 1) // #0A84FF
        UISegmentedControl.appearance().selectedSegmentTintColor = accentColor
        UISegmentedControl.appearance().setTitleTextAttributes(
            [.foregroundColor: UIColor.white],
            for: .normal
        )
        UISegmentedControl.appearance().setTitleTextAttributes(
            [.foregroundColor: UIColor.white],
            for: .selected
        )
    }
    
    var body: some Scene {
        WindowGroup {
            SessionView()
                .environmentObject(authService)
                .environmentObject(themeManager)

                .onOpenURL { url in
                    print("🔗 Opened URL:", url.absoluteString)

                    // 1️⃣ Extract fragment (everything after #)
                    guard let fragment = url.fragment else {
                        print("❌ No URL fragment found")
                        return
                    }

                    print("🧩 URL Fragment:", fragment)

                    // 2️⃣ Convert fragment into query items
                    let fragmentItems = URLComponents(string: "?\(fragment)")?.queryItems

                    guard
                        let accessToken = fragmentItems?.first(where: { $0.name == "access_token" })?.value,
                        let refreshToken = fragmentItems?.first(where: { $0.name == "refresh_token" })?.value
                    else {
                        print("❌ Missing access or refresh token")
                        return
                    }

                    let type = fragmentItems?
                        .first(where: { $0.name == "type" })?.value

                    Task {
                        do {
                            // 3️⃣ Manually set the session
                            try await SupabaseService.shared.client.auth.setSession(
                                accessToken: accessToken,
                                refreshToken: refreshToken
                            )

                            print("✅ Supabase session restored from fragment")

                            await MainActor.run {
                                if type == "recovery" {
                                    AuthService.shared.passwordFlow = .reset
                                } else {
                                    AuthService.shared.passwordFlow = .set
                                }

                                AuthService.shared.needsPasswordReset = true
                                showResetPassword = true
                            }

                        } catch {
                            print("❌ Failed to set Supabase session")
                            dump(error)
                        }
                    }
                }


                .sheet(isPresented: $showResetPassword) {
                    ResetPasswordView()
                        .environmentObject(authService)
                        .environmentObject(themeManager)
                        .onDisappear {
                            showResetPassword = false
                            authService.needsPasswordReset = false
                        }
                }
        }
    }
}

