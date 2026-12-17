#if PREMIUM
import SwiftUI

/// Pro page → Styles: a card per Pro style, each with a small preview of the
/// window. Clicking a card applies it (and switches to its dark or light mode).
/// The built-in styles stay in Settings → Appearance.
struct ProThemesGrid: View {
    let scheme: ColorScheme
    /// False without a license: cards are a preview only.
    let enabled: Bool

    @CurrentAppearance private var appearance

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 14)], spacing: 14) {
            ForEach(ThemeStyle.proStyles) { style in
                ProThemeCard(style: style, isSelected: enabled && appearance.style == style, scheme: scheme) {
                    apply(style)
                }
                .disabled(!enabled)
            }
        }
    }

    private func apply(_ style: ThemeStyle) {
        withAnimation(.easeInOut(duration: 0.25)) { appearance.select(style) }
    }
}

/// One style: a mini window (sidebar, content, player bar) in the style's own
/// colours, its name, and "Dark · Glass" style tags.
private struct ProThemeCard: View {
    let style: ThemeStyle
    let isSelected: Bool
    let scheme: ColorScheme
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                preview
                    .frame(height: 96)
                HStack(spacing: 6) {
                    Text(style.label)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.text(scheme))
                    Spacer(minLength: 4)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(Theme.accent(scheme))
                    }
                }
                Text("\(style.isDark ? "Dark" : "Light") · \(style.isGlass ? "Frosted glass" : "Solid")")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.secondaryText(scheme))
            }
            .padding(10)
            .squircle(hover && isEnabled ? Theme.hover(scheme) : Color.clear, radius: Theme.R.lg)
            .squircleStroke(isSelected ? Theme.accent(scheme) : Theme.divider(scheme),
                            lineWidth: isSelected ? 2 : 1, radius: Theme.R.lg)
            .contentShape(Squircle(radius: Theme.R.lg))
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.easeOut(duration: 0.12), value: hover)
        .help(isEnabled ? "Use \(style.label)" : "Unlock myTunes Pro to use \(style.label)")
    }

    /// A tiny window in this style. Glass styles get a made-up "desktop" behind
    /// them, since the real glass shows whatever is behind the window.
    private var preview: some View {
        let mode: ColorScheme = style.isDark ? .dark : .light
        return ZStack {
            if style.isGlass {
                LinearGradient(colors: style.isDark
                                    ? [Color(red: 0.22, green: 0.28, blue: 0.45), Color(red: 0.45, green: 0.28, blue: 0.32)]
                                    : [Color(red: 0.72, green: 0.80, blue: 0.92), Color(red: 0.93, green: 0.80, blue: 0.80)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            style.window
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    glassy(style.panel).frame(width: 40)          // sidebar
                    VStack(alignment: .leading, spacing: 5) {  // content: a few "song rows"
                        ForEach(0..<3, id: \.self) { i in
                            Capsule()
                                .fill(Theme.text(mode).opacity(i == 0 ? 0.55 : 0.25))
                                .frame(width: i == 0 ? 54 : 74, height: 5)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 6)
                    Spacer(minLength: 0)
                }
                ZStack(alignment: .center) {                  // player bar with the accent play button
                    glassy(style.bar)
                    Circle().fill(Theme.accent(mode)).frame(width: 9, height: 9)
                }
                .frame(height: 16)
            }
            .padding(6)
        }
        .clipShape(Squircle(radius: Theme.R.md))
        .overlay(Squircle(radius: Theme.R.md).strokeBorder(Color.black.opacity(0.12), lineWidth: 1))
    }

    /// A panel or bar in `color`. In the app, glass panels are a material plus
    /// a tint; a light white wash stands in for the material here.
    private func glassy(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(color)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(style.isGlass ? Color.white.opacity(style.isDark ? 0.06 : 0.35) : Color.clear))
    }
}
#endif
