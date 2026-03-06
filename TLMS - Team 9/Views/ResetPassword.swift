
import Foundation
import SwiftUI

struct ResetPasswordView: View {

    // MARK: - ViewModel
    @StateObject private var viewModel = ResetPasswordViewModel()

    // MARK: - UI State
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false

    // MARK: - Environment
    @EnvironmentObject private var themeManager: ThemeManager
    @EnvironmentObject private var authService: AuthService
    @Environment(\.dismiss) private var dismiss

    // MARK: - Computed
    private var passwordStrength: PasswordStrength {
        PasswordStrength.evaluate(newPassword)
    }

    private var isFormValid: Bool {
        !newPassword.isEmpty &&
        newPassword == confirmPassword &&
        passwordStrength != .weak &&
        passwordStrength != .empty
    }

    private var isSetPasswordFlow: Bool {
        authService.passwordFlow == .set
    }

    // MARK: - Body
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {

                        titleSection
                        passwordCard
                        errorView
                        primaryButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }

                if isLoading {
                    loadingOverlay
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                leadingToolbar
            }
            .onChange(of: viewModel.isSuccess) { success in
                if success {
                    dismiss()
                }
            }
        }
    }

    // MARK: - Toolbar
    private var leadingToolbar: ToolbarItem<Void, some View> {
        ToolbarItem(placement: .navigationBarLeading) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(themeManager.colors.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .disabled(isLoading)
        }
    }

    // MARK: - Title Section
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text(isSetPasswordFlow ? "Set password" : "Reset password")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(themeManager.colors.textPrimary)

            Text(
                isSetPasswordFlow
                ? "Welcome! Please create a strong password to activate your account."
                : "Your identity has been verified. Please enter a new strong password below."
            )
            .font(.system(size: 16, design: .rounded))
            .foregroundStyle(themeManager.colors.textSecondary)
        }
    }

    // MARK: - Card
    private var passwordCard: some View {
        VStack(alignment: .leading, spacing: 16) {

            PasswordFieldView(
                title: "New Password",
                placeholder: "••••••••",
                text: $newPassword
            )

            PasswordStrengthView(strength: passwordStrength)

            Divider().overlay(themeManager.colors.divider)

            PasswordFieldView(
                title: "Confirm Password",
                placeholder: "••••••••",
                text: $confirmPassword,
                showToggle: false,
                leadingSystemImage: "arrow.counterclockwise"
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(themeManager.colors.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(themeManager.colors.borderColor)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 18, y: 10)
    }

    // MARK: - Error View
    private var errorView: some View {
        Group {
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(themeManager.colors.statusDanger)
            }
        }
    }

    // MARK: - Primary Button
    private var primaryButton: some View {
        Button {
            Task {
                isLoading = true
                await viewModel.updatePassword(newPassword: newPassword)
                isLoading = false
            }
        } label: {
            Text(
                isLoading
                ? (isSetPasswordFlow ? "Creating..." : "Resetting...")
                : (isSetPasswordFlow ? "Create Password" : "Reset Password")
            )
            .font(.system(size: 18, weight: .semibold, design: .rounded))
        }
        .buttonStyle(
            SubtlePrimaryButtonStyle(
                isEnabled: isFormValid && !isLoading,
                themeManager: themeManager
            )
        )
        .disabled(!isFormValid || isLoading)
    }

    // MARK: - Loading Overlay
    private var loadingOverlay: some View {
        Color.black.opacity(0.45)
            .ignoresSafeArea()
            .overlay(
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(themeManager.colors.textPrimary)
            )
    }
}

// MARK: - Preview
#Preview {
    ResetPasswordView()
        .environmentObject(ThemeManager.shared)
        .environmentObject(AuthService.shared)
        .preferredColorScheme(.dark)
}
