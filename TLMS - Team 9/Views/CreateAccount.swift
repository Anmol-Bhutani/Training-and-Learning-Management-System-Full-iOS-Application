

import Foundation
import SwiftUI

// MARK: - Create Account Screen

struct CreateAccountView: View {

    enum AccountType: String, CaseIterable, Identifiable {
        case learner = "Learner"
        var id: String { rawValue }
    }
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = CreateAccountViewModel()   // ✅ ADDED
    @EnvironmentObject var themeManager: ThemeManager

    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var email: String = ""
    @State private var accountType: AccountType = .learner
    @State private var department: Department = .computerScience
    @State private var password: String = ""
    @State private var confirmPassword: String = ""

    private var strength: PasswordStrength { PasswordStrength.evaluate(password) }

    var body: some View {
        ZStack {
            background

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    userDetailsCard
                    learnerInfoCard
                    securityCard
                    ctaSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
                .padding(.top, 8)
            }
        }
        .navigationBarHidden(true)
        .onChange(of: viewModel.isSuccess) { success in
            if success {
                dismiss()
            }
        }
    }
}

// MARK: - Header

private extension CreateAccountView {
    var background: some View {
        themeManager.colors.background
        .ignoresSafeArea()
    }

    var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            TopBar(title: "") {
                dismiss()
            }

            Text("Let’s get started")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(themeManager.colors.textPrimary)

            Text("Enter your details below to create your new account.")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(themeManager.colors.textSecondary)
        }
    }
}

// MARK: - Cards

private extension CreateAccountView {

    var userDetailsCard: some View {
        CardContainerView {
            VStack(spacing: 14) {
                InputFieldView(
                    title: "First Name",
                    placeholder: "e.g. Alex",
                    systemImage: "person",
                    text: $firstName,
                    keyboardType: .default,
                    textContentType: .givenName,
                    autocapitalization: .words
                )
                .onChange(of: firstName) { newValue in
                    // Only allow letters (no numbers or special characters)
                    let filtered = newValue.filter { $0.isLetter }
                    if filtered != newValue { firstName = filtered }
                }
                
                InputFieldView(
                    title: "Last Name (Optional)",
                    placeholder: "e.g. Johnson",
                    systemImage: "person.fill",
                    text: $lastName,
                    keyboardType: .default,
                    textContentType: .familyName,
                    autocapitalization: .words
                )
                .onChange(of: lastName) { newValue in
                    // Only allow letters (no numbers or special characters)
                    let filtered = newValue.filter { $0.isLetter }
                    if filtered != newValue { lastName = filtered }
                }

                InputFieldView(
                    title: "Email Address",
                    placeholder: "e.g. alex.j@university.edu",
                    systemImage: "envelope",
                    text: $email,
                    keyboardType: .emailAddress,
                    textContentType: .emailAddress,
                    autocapitalization: .never
                )
            }
        }
    }

    var accountTypeCard: some View {
        CardContainerView {
            VStack(alignment: .leading, spacing: 14) {
                CardTitle("ACCOUNT TYPE")

                SegmentedToggle(
                    items: AccountType.allCases,
                    selection: $accountType
                ) { item in
                    HStack(spacing: 6) {
                        Text(item.rawValue)
                        if item == accountType {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                    }
                }
            }
        }
    }

    var learnerInfoCard: some View {
        CardContainerView {
            VStack(alignment: .leading, spacing: 14) {
                CardTitle("LEARNER INFO")

                VStack(alignment: .leading, spacing: 10) {
                    Text("Department")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(themeManager.colors.textSecondary)

                    Menu {
                        ForEach(Department.allCases) { dept in
                            Button {
                                department = dept
                            } label: {
                                HStack {
                                    Text(dept.rawValue)
                                    if department == dept {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "graduationcap")
                                .foregroundStyle(themeManager.colors.iconSecondary)
                                .frame(width: 22)

                            Text(department.rawValue)
                                .foregroundStyle(themeManager.colors.textPrimary)

                            Spacer()

                            Image(systemName: "chevron.down")
                                .foregroundStyle(themeManager.colors.iconSecondary)
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(themeManager.colors.inputBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        }
                    }
                }
            }
        }
    }

    var securityCard: some View {
        CardContainerView {
            VStack(alignment: .leading, spacing: 14) {
                CardTitle("SECURITY")

                PasswordFieldView(
                    title: "Password",
                    placeholder: "••••••••",
                    text: $password
                )

                PasswordStrengthView(strength: strength)

                PasswordFieldView(
                    title: "Confirm Password",
                    placeholder: "••••••••",
                    text: $confirmPassword,
                    showToggle: false,
                    leadingSystemImage: "arrow.counterclockwise"
                )
            }
        }
    }
}

// MARK: - CTA (Supabase Connected)

private extension CreateAccountView {

    var ctaSection: some View {
        VStack(spacing: 14) {

            // ✅ Error from Supabase
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(themeManager.colors.statusDanger)
                    .font(.caption)
            }

            Button {
                Task {
                    await viewModel.createAccount(
                        firstName: firstName,
                        lastName: lastName,
                        email: email,
                        password: password,
                        confirmPassword: confirmPassword,
                        accountType: accountType.rawValue,
                        department: department.rawValue
                    )
                }
            } label: {
                ctaButtonLabel
            }
            .buttonStyle(PrimaryButtonStyle(themeManager: themeManager))
            .disabled(viewModel.isLoading)
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var ctaButtonLabel: some View {
        if viewModel.isLoading {
            ProgressView()
                .tint(themeManager.colors.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        } else {
            Text("Create Account")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
    }
}

// MARK: - EVERYTHING BELOW IS YOUR UI (UNCHANGED)

struct CardContainerView<Content: View>: View {
    @ViewBuilder var content: Content
    @EnvironmentObject var themeManager: ThemeManager // Added for themeManager.colors.cardBackground
    var body: some View {
        content
            .padding(16)
            .background(themeManager.colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct CardTitle: View {
    @EnvironmentObject var themeManager: ThemeManager
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(themeManager.colors.textMuted)
    }
}

// ⬇️ rest of your UI helpers unchanged ⬇️
// (InputFieldView, PasswordFieldView, PasswordStrength, SegmentedToggle, TopBar, ButtonStyle, Color hex, Preview)
// KEEP AS-IS — NO CHANGES REQUIRED

struct InputFieldView: View {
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
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(themeManager.colors.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .foregroundStyle(themeManager.colors.iconSecondary)
                    .frame(width: 22)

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
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(themeManager.colors.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            }
        }
    }
}

struct PasswordFieldView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let placeholder: String

    @Binding var text: String

    var showToggle: Bool = true
    var leadingSystemImage: String = "lock"

    @State private var isVisible: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(themeManager.colors.textSecondary)

            HStack(spacing: 10) {
                Image(systemName: leadingSystemImage)
                    .foregroundStyle(themeManager.colors.iconSecondary)
                    .frame(width: 22)

                Group {
                    if isVisible {
                        TextField("", text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .placeholder(when: text.isEmpty) {
                                Text(placeholder)
                                    .foregroundStyle(themeManager.colors.textMuted)
                            }
                    } else {
                        SecureField("", text: $text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .placeholder(when: text.isEmpty) {
                                Text(placeholder)
                                    .foregroundStyle(themeManager.colors.textMuted)
                            }
                    }
                }
                .foregroundStyle(themeManager.colors.textPrimary)
                .tint(themeManager.colors.accentBlue)

                if showToggle {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isVisible.toggle()
                        }
                    } label: {
                        Image(systemName: isVisible ? "eye.slash" : "eye")
                            .foregroundStyle(themeManager.colors.iconSecondary)
                            .padding(6)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isVisible ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(themeManager.colors.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            }
        }
    }
}


struct SegmentedToggle<Item: Hashable & Identifiable & Equatable, Label: View>: View {
    @EnvironmentObject var themeManager: ThemeManager
    let items: [Item]
    @Binding var selection: Item
    @ViewBuilder var label: (Item) -> Label

    var body: some View {
        HStack(spacing: 10) {
            ForEach(items) { item in
                let isSelected = item == selection

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                        selection = item
                    }
                } label: {
                    label(item)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(isSelected ? themeManager.colors.textPrimary : themeManager.colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(isSelected ? themeManager.colors.textPrimary.opacity(0.10) : Color.clear)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(themeManager.colors.textPrimary.opacity(isSelected ? 0.14 : 0.06), lineWidth: 1)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(themeManager.colors.inputBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        }
    }
}

struct TopBar: View {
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

// MARK: - Button Style

//struct PrimaryButtonStyle: ButtonStyle {
//    func makeBody(configuration: Configuration) -> some View {
//        configuration.label
//            .background(
//                RoundedRectangle(cornerRadius: 16, style: .continuous)
//                    .fill(Color(hex: "#1392EC"))
//            )
//            .scaleEffect(configuration.isPressed ? 0.98 : 1)
//            .opacity(configuration.isPressed ? 0.92 : 1)
//            .animation(.easeInOut(duration: 0.13), value: configuration.isPressed)
//    }
//}

// MARK: - Utilities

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
    CreateAccountView()
}


