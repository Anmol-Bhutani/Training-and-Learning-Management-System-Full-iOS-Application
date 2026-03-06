
import SwiftUI

struct SubtlePrimaryButtonStyle: ButtonStyle {

    var isEnabled: Bool = true
    @ObservedObject var themeManager: ThemeManager

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(
                isEnabled
                ? themeManager.colors.accentBlue
                : themeManager.colors.accentBlue.opacity(0.35)
            )
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(themeManager.colors.textPrimary.opacity(0.04))
            .clipShape(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(themeManager.colors.borderColor, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.9 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}
