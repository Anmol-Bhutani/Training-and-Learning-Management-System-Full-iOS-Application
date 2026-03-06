

import Foundation
import SwiftUI

// MARK: - Login Screen

struct LoginView: View {

@StateObject private var viewModel = LoginViewModel()
@EnvironmentObject var themeManager: ThemeManager
    
@State private var email: String = ""
@State private var password: String = ""

@State private var isPasswordVisible: Bool = false
@State private var showSignup = false
@State private var showForgotPassword = false
@State private var validationMessage: String? = nil
@State private var emailCheckTask: Task<Void, Never>? = nil



    var body: some View {
        ZStack {
            background
            
            VStack(spacing: 24) {
                header
                
                hero
                
                headings
                
                form
                
                actions
                
                if let validationMessage = validationMessage {
                    Text(validationMessage)
                        .foregroundStyle(AppColors.statusDanger)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .multilineTextAlignment(.center)
                }
                
                primaryCTA
                
                footer
            }
            .frame(maxWidth: 420)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showSignup) {
            CreateAccountView()
        }
        .alert("Account Suspended", isPresented: $viewModel.isSuspended) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your account has been suspended. Contact admin for further details.")
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
        .sheet(isPresented: $viewModel.requiresOTP) {
            OTPVerificationView(viewModel: viewModel)
        }
    }
}

// MARK: - Sections

private extension LoginView {
var background: some View {
    themeManager.colors.background
        .ignoresSafeArea()
}

var header: some View {
    EmptyView()
}

var hero: some View {
    ZStack {
        Circle()
            .fill(AppColors.accentBlue.opacity(0.18))
            .frame(width: 96, height: 96)

        Image(systemName: "graduationcap.fill")
            .font(.system(size: 40, weight: .semibold, design: .rounded))
            .foregroundStyle(AppColors.accentBlue)
    }
    .padding(.top, 8)
}

var headings: some View {
    VStack(spacing: 10) {
        Text("Welcome Back")
            .font(.system(.largeTitle, design: .rounded).weight(.bold))
            .foregroundStyle(themeManager.colors.textPrimary)

        Text("Enter your details to access your courses.")
            .font(.system(.body, design: .rounded))
            .foregroundStyle(themeManager.colors.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(.center)
}

var form: some View {
    VStack(alignment: .leading, spacing: 16) {
        VStack(alignment: .leading, spacing: 8) {
            LoginInputFieldView(
                title: "Email Address",
                placeholder: "learner@university.edu",
                systemImage: "envelope",
                text: $email,
                keyboardType: .emailAddress,
                textContentType: .username,
                autocapitalization: .never
            )
            .onChange(of: email) { newValue in
                // Cancel any pending validation task
                emailCheckTask?.cancel()
                
                // Start a new validation task with a delay (debouncing)
                emailCheckTask = Task {
                    try? await Task.sleep(nanoseconds: 800_000_000) // 0.8 second delay
                    
                    if !Task.isCancelled {
                        await viewModel.checkEmailExists(email: newValue)
                    }
                }
            }
            
            // Show validation message
            if let emailValidationMessage = viewModel.emailValidationMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption)
                    Text(emailValidationMessage)
                        .font(.system(.caption, design: .rounded).weight(.medium))
                }
                .foregroundStyle(AppColors.statusDanger.opacity(0.9))
                .padding(.horizontal, 4)
            }
        }

        LoginPasswordFieldView(
            title: "Password",
            placeholder: "••••••••",
            text: $password,
            isVisible: $isPasswordVisible
        )
    }
    .padding(.top, 4)
}

var actions: some View {
    HStack {
        Spacer()
        Button {
            showForgotPassword = true
        } label: {
            Text("Forgot Password?")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(AppColors.accentBlue)
        }
        .buttonStyle(.plain)
    }
}

    var isLoginEnabled: Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedEmail.isEmpty && !trimmedPassword.isEmpty
    }

    var primaryCTA: some View {
        Button {
            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !trimmedEmail.isEmpty, !trimmedPassword.isEmpty else {
                validationMessage = "Invalid input. Please enter your email and password."
                return
            }

            validationMessage = nil

            Task {
                await viewModel.login(
                    email: trimmedEmail,
                    password: trimmedPassword
                )

                if let error = viewModel.errorMessage {
                    validationMessage = error
                }
            }

        } label: {
            if viewModel.isLoading {
                ProgressView()
                    .tint(themeManager.colors.textPrimary)
            } else {
                Text("Log In")
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
            }
        }
        .buttonStyle(LoginPrimaryButtonStyle(themeManager: themeManager))
        .disabled(!isLoginEnabled || viewModel.isLoading)
        .opacity(isLoginEnabled ? 1.0 : 0.5)
        .shadow(color: .black.opacity(0.25), radius: 14, x: 0, y: 8)
    }



var footer: some View {
    HStack(spacing: 6) {
        Text("Don’t have an account?")
            .foregroundStyle(themeManager.colors.textSecondary)

        Button {
            showSignup = true
        } label: {
            Text("Sign Up")
                .foregroundStyle(themeManager.colors.accentBlue)
                .fontWeight(.semibold)
        }
        .buttonStyle(.plain)
    }
    .font(.system(.subheadline, design: .rounded))
    .padding(.top, 6)
    .padding(.bottom, 6)
}
}

// MARK: - Reusable Components

struct LoginInputFieldView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let placeholder: String
    let systemImage: String

    @Binding var text: String

    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var autocapitalization: TextInputAutocapitalization = .sentences

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(themeManager.colors.textPrimary)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .foregroundStyle(themeManager.colors.iconSecondary)

                TextField("", text: $text)
                    .textInputAutocapitalization(autocapitalization)
                    .keyboardType(keyboardType)
                    .textContentType(textContentType)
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

struct LoginPasswordFieldView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let placeholder: String

    @Binding var text: String
    @Binding var isVisible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(themeManager.colors.textPrimary)

            HStack(spacing: 10) {
                Group {
                    if isVisible {
                        TextField("", text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    } else {
                        SecureField("", text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    }
                }
                .foregroundStyle(themeManager.colors.textPrimary)
                .tint(themeManager.colors.accentBlue)
                .placeholder(when: text.isEmpty) {
                    Text(placeholder)
                        .foregroundStyle(themeManager.colors.textMuted)
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isVisible.toggle()
                    }
                } label: {
                    Image(systemName: isVisible ? "eye.slash" : "eye")
                        .foregroundStyle(themeManager.colors.textSecondary)
                        .padding(6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isVisible ? "Hide password" : "Show password")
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

struct SocialLoginButton: View {
    @EnvironmentObject var themeManager: ThemeManager
    enum Icon {
        case google
        case apple

        var image: Image {
            switch self {
            case .google:
                return Image(systemName: "g.circle")
            case .apple:
                return Image(systemName: "apple.logo")
            }
        }
    }

    let title: String
    let icon: Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                icon.image
                    .font(.system(size: 18, weight: .semibold, design: .rounded))

                Text(title)
                    .font(.system(.headline, design: .rounded).weight(.semibold))
            }
            .foregroundStyle(themeManager.colors.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(themeManager.colors.textPrimary.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialButtonStyle())
    }
}

// MARK: - Shared Styles / Utilities

struct LoginTopBar: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let onBack: () -> Void

    var body: some View {
        ZStack {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(themeManager.colors.textPrimary)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(themeManager.colors.textPrimary)
                        .padding(8)
                        .background(themeManager.colors.textPrimary.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
        .padding(.vertical, 8)
    }
}

struct LoginPrimaryButtonStyle: ButtonStyle {
    @ObservedObject var themeManager: ThemeManager
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(themeManager.colors.accentBlue)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeInOut(duration: 0.13), value: configuration.isPressed)
    }
}

struct SocialButtonStyle: ButtonStyle {
func makeBody(configuration: Configuration) -> some View {
    configuration.label
        .scaleEffect(configuration.isPressed ? 0.98 : 1)
        .opacity(configuration.isPressed ? 0.9 : 1)
        .animation(.easeInOut(duration: 0.13), value: configuration.isPressed)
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

// MARK: - Preview

#Preview {
LoginView()
}
