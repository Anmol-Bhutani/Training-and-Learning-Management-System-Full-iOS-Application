

import Foundation
import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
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
