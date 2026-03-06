
import Foundation
import SwiftUI

struct PasswordStrengthView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let strength: PasswordStrength

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                StrengthBar(filled: strength.level >= 1, color: strength.color(themeManager: themeManager))
                StrengthBar(filled: strength.level >= 2, color: strength.color(themeManager: themeManager))
                StrengthBar(filled: strength.level >= 3, color: strength.color(themeManager: themeManager))
                StrengthBar(filled: strength.level >= 4, color: strength.color(themeManager: themeManager))
            }

            Text("Password strength: \(strength.label)")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(themeManager.colors.textSecondary)
        }
        .padding(.top, 2)
    }

    private struct StrengthBar: View {
        let filled: Bool
        let color: Color

        var body: some View {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(filled ? color : Color.white.opacity(0.10))
                .frame(height: 6)
        }
    }
}

enum PasswordStrength: Equatable {
    case empty
    case weak
    case medium
    case strong

    var level: Int {
        switch self {
        case .empty: return 0
        case .weak: return 1
        case .medium: return 3
        case .strong: return 4
        }
    }

    var label: String {
        switch self {
        case .empty: return ""
        case .weak: return "Weak"
        case .medium: return "Medium"
        case .strong: return "Strong"
        }
    }

    func color(themeManager: ThemeManager) -> Color {
        switch self {
        case .empty: return .clear
        case .weak: return themeManager.colors.statusDanger
        case .medium: return themeManager.colors.statusWarning
        case .strong: return themeManager.colors.statusSuccess
        }
    }

    static func evaluate(_ password: String) -> PasswordStrength {
        guard !password.isEmpty else { return .empty }

        let lengthScore = min(password.count, 12)
        let hasUpper = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let hasLower = password.range(of: "[a-z]", options: .regularExpression) != nil
        let hasNumber = password.range(of: "[0-9]", options: .regularExpression) != nil
        let hasSymbol = password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil

        var score = 0
        if lengthScore >= 8 { score += 1 }
        if hasUpper { score += 1 }
        if hasLower { score += 1 }
        if hasNumber { score += 1 }
        if hasSymbol { score += 1 }

        switch score {
        case 0...1: return .weak
        case 2...3: return .medium
        default: return .strong
        }
    }
}
