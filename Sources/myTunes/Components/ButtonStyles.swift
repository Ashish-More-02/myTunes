import SwiftUI

// MARK: - Button styles

/// Rounded-rectangle push button used throughout Settings and the Queue header.
struct SquircleButtonStyle: ButtonStyle {
    enum Variant { case tinted, prominent, destructive }
    var variant: Variant = .tinted
    var radius: CGFloat = Theme.R.md
    var scheme: ColorScheme

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let bg: Color
        let fg: Color
        switch variant {
        case .tinted:
            bg = Theme.hover(scheme).opacity(pressed ? 1.6 : 1)
            fg = Theme.text(scheme)
        case .prominent:
            bg = Theme.accent(scheme).opacity(pressed ? 0.85 : 1)
            fg = Theme.onAccent(scheme)
        case .destructive:
            bg = Color.red.opacity(pressed ? 0.85 : 0.9)
            fg = .white
        }
        return configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(fg)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .squircle(bg, radius: radius)
            .contentShape(Squircle(radius: radius))
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

/// Small capsule button (e.g. "Close" on search results).
struct CapsulePillButtonStyle: ButtonStyle {
    enum Variant { case tinted, accent }
    var variant: Variant = .tinted
    var scheme: ColorScheme

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let bg: Color
        let fg: Color
        switch variant {
        case .tinted:
            bg = Theme.hover(scheme).opacity(pressed ? 1.6 : 1)
            fg = Theme.text(scheme)
        case .accent:
            bg = Theme.accent(scheme).opacity(pressed ? 0.18 : 0.14)
            fg = Theme.accent(scheme)
        }
        return configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(fg)
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(Capsule(style: .continuous).fill(bg))
            .contentShape(Capsule(style: .continuous))
            .scaleEffect(pressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}
