import SwiftUI

/// Standard SafeCheck button style using theme-aware colors.
struct SCButtonStyle: ButtonStyle {
    let filled: Bool
    let theme: AppTheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(filled ? theme.background : theme.primaryText)
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(filled ? theme.accent : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(theme.accent, lineWidth: filled ? 0 : 2)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
