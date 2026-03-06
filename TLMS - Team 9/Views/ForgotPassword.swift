

import Foundation
import SwiftUI

struct ForgotPasswordView: View {

    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ForgotPasswordViewModel()
    @State private var email = ""

    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 28) {

                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .font(.system(size: 20, weight: .medium))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Forgot password?")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(themeManager.colors.textPrimary)

                    Text("Enter your email to receive a password reset link.")
                        .foregroundColor(themeManager.colors.textSecondary)
                }

                // Email Input Field
                ForgotPasswordInputField(
                    title: "Email Address",
                    placeholder: "e.g. alex@university.edu",
                    systemImage: "envelope",
                    text: $email
                )

                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundColor(themeManager.colors.statusDanger)
                        .font(.caption)
                }

                Button {
                    Task {
                        await viewModel.sendResetEmail(email: email)
                    }
                } label: {
                    if viewModel.isLoading {
                        ProgressView().tint(themeManager.colors.textPrimary)
                    } else {
                        Text("Send Reset Link")
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(themeManager.colors.accentBlue)
                .cornerRadius(18)

                if viewModel.isSuccess {
                    Text("Reset link sent! Check your email.")
                        .foregroundColor(themeManager.colors.statusSuccess)
                        .font(.caption)
                }

                Spacer()

            }
            .padding(24)
        }
        .navigationBarHidden(true)
        .onChange(of: viewModel.isSuccess) { success in
            if success {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Reusable Component
struct ForgotPasswordInputField: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let placeholder: String
    let systemImage: String
    @Binding var text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(themeManager.colors.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .foregroundStyle(themeManager.colors.iconSecondary)

                TextField("", text: $text)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .foregroundStyle(themeManager.colors.textPrimary)
                    .tint(themeManager.colors.accentBlue)
                    .placeholder(when: text.isEmpty) {
                        Text(placeholder)
                            .foregroundStyle(themeManager.colors.textMuted)
                    }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(themeManager.colors.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func placeholder<Content: View>(when shouldShow: Bool, alignment: Alignment = .leading, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: alignment) {
            if shouldShow {
                content()
            }
            self
        }
    }
}

#Preview {
    ForgotPasswordView()
}
