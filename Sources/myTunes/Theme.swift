import SwiftUI
import AppKit

enum Theme {
    static let navy = Color(red: 26/255, green: 50/255, blue: 99/255)
    static let slate = Color(red: 84/255, green: 119/255, blue: 146/255)
    static let amber = Color(red: 250/255, green: 185/255, blue: 91/255)
    static let cream = Color(red: 232/255, green: 226/255, blue: 219/255)
    static let coffee = Color(red: 78/255, green: 52/255, blue: 36/255)

    static let darkBg = Color(red: 10/255, green: 20/255, blue: 40/255)

    enum R {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 9
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let hero: CGFloat = 28
    }

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? amber : coffee
    }

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkBg : cream
    }

    static func panel(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? navy.opacity(0.85) : Color.white.opacity(0.5)
    }

    static func barBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? navy : Color.white.opacity(0.7)
    }

    static func text(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? cream : navy
    }

    static func secondaryText(_ scheme: ColorScheme) -> Color {
        slate
    }

    static func hover(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : navy.opacity(0.08)
    }

    static func divider(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : navy.opacity(0.1)
    }
}

struct Squircle: InsettableShape {
    var radius: CGFloat
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = max(0, radius - insetAmount)
        return RoundedRectangle(cornerRadius: r, style: .continuous)
            .path(in: rect.insetBy(dx: insetAmount, dy: insetAmount))
    }

    func inset(by amount: CGFloat) -> Squircle {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

extension View {
    func squircle(_ color: Color, radius: CGFloat = Theme.R.lg) -> some View {
        background(Squircle(radius: radius).fill(color))
    }

    func squircleStroke(_ color: Color, lineWidth: CGFloat = 1, radius: CGFloat = Theme.R.lg) -> some View {
        overlay(Squircle(radius: radius).strokeBorder(color, lineWidth: lineWidth))
    }

    func squircleClip(radius: CGFloat = Theme.R.lg) -> some View {
        clipShape(Squircle(radius: radius))
    }
}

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
            fg = scheme == .dark ? Theme.navy : Theme.cream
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

struct ChromeButton<Label: View>: View {
    var size: CGFloat = 32
    var radius: CGFloat = Theme.R.md
    var scheme: ColorScheme
    var action: () -> Void
    @ViewBuilder var label: () -> Label
    @State private var hover = false
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            label()
                .frame(width: size, height: size)
                .foregroundColor(Theme.text(scheme))
                .background(
                    Squircle(radius: radius)
                        .fill(hover ? Theme.hover(scheme) : Color.clear)
                )
                .contentShape(Squircle(radius: radius))
                .scaleEffect(pressed ? 0.92 : 1)
                .animation(.easeOut(duration: 0.1), value: pressed)
                .animation(.easeOut(duration: 0.12), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in pressed = false }
        )
    }
}

struct SquircleSegmented<T: Hashable>: View {
    @Binding var selection: T
    let options: [(value: T, label: String, icon: String?)]
    let scheme: ColorScheme
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                segment(for: option)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(Theme.hover(scheme).opacity(0.7))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Theme.divider(scheme), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func segment(for option: (value: T, label: String, icon: String?)) -> some View {
        let isSelected = selection == option.value
        Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                selection = option.value
            }
        } label: {
            HStack(spacing: 6) {
                if let icon = option.icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(option.label)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(isSelected ? Theme.accent(scheme) : Theme.secondaryText(scheme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 12)
            .background(
                ZStack {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(scheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.95))
                            .shadow(color: Color.black.opacity(scheme == .dark ? 0.25 : 0.08),
                                    radius: 3, y: 1)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Theme styles (solid / glass variants per color scheme)

enum ThemeStyle: String, CaseIterable, Identifiable {
    // Dark styles
    case blue, blueGlass, graphiteGlass
    // Light styles
    case cream, frostGlass

    var id: String { rawValue }

    static func options(for scheme: ColorScheme) -> [ThemeStyle] {
        scheme == .dark ? [.blue, .blueGlass, .graphiteGlass] : [.cream, .frostGlass]
    }

    static func defaultStyle(for scheme: ColorScheme) -> ThemeStyle {
        scheme == .dark ? .graphiteGlass : .cream
    }

    /// Returns the stored style if it belongs to `scheme`, otherwise that scheme's default.
    static func resolve(_ raw: String, for scheme: ColorScheme) -> ThemeStyle {
        if let s = ThemeStyle(rawValue: raw), options(for: scheme).contains(s) { return s }
        return defaultStyle(for: scheme)
    }

    var label: String {
        switch self {
        case .blue: return "Blue"
        case .blueGlass: return "Blue Glass"
        case .graphiteGlass: return "Graphite Glass"
        case .cream: return "Cream"
        case .frostGlass: return "Frost Glass"
        }
    }

    var icon: String {
        switch self {
        case .blue, .cream: return "square.fill"
        case .blueGlass, .graphiteGlass, .frostGlass: return "drop.fill"
        }
    }

    var isGlass: Bool { self != .blue && self != .cream }

    /// Colour laid over the blurred desktop so text stays readable.
    var windowTint: Color {
        switch self {
        case .blue: return Theme.darkBg
        case .cream: return Theme.cream
        case .blueGlass: return Theme.darkBg.opacity(0.63)
        case .graphiteGlass: return Color.black.opacity(0.44)
        case .frostGlass: return Theme.cream.opacity(0.54)
        }
    }

    /// Tint for floating panels (sidebar, cards, player bar) on top of the window.
    var panelTint: Color {
        switch self {
        case .blue: return Theme.navy.opacity(0.85)
        case .cream: return Color.white.opacity(0.5)
        case .blueGlass: return Theme.navy.opacity(0.42)
        case .graphiteGlass: return Color.white.opacity(0.07)
        case .frostGlass: return Color.white.opacity(0.42)
        }
    }
}

private struct ThemeStyleKey: EnvironmentKey {
    static let defaultValue: ThemeStyle = .graphiteGlass
}

extension EnvironmentValues {
    var themeStyle: ThemeStyle {
        get { self[ThemeStyleKey.self] }
        set { self[ThemeStyleKey.self] = newValue }
    }
}

// MARK: - Glass building blocks

/// Blurs whatever is *behind the window* (desktop, other apps): the real "glass" layer.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var scheme: ColorScheme

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.state = .active // stay glassy even when the window is not focused
        update(view)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        update(view)
    }

    private func update(_ view: NSVisualEffectView) {
        view.material = material
        view.blendingMode = blendingMode
        view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
    }
}

enum ThemeSurface {
    case window   // full-window backdrop
    case panel    // sidebar, cards, settings sections
    case bar      // player bar
}

private struct ThemedSurfaceModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.themeStyle) private var style
    let surface: ThemeSurface
    let scheme: ColorScheme
    let shape: S

    func body(content: Content) -> some View {
        content.background(background)
    }

    @ViewBuilder
    private var background: some View {
        if style.isGlass {
            glass
        } else {
            shape.fill(solidColor)
        }
    }

    private var solidColor: Color {
        switch surface {
        case .window: return Theme.background(scheme)
        case .panel: return Theme.panel(scheme)
        case .bar: return Theme.barBackground(scheme)
        }
    }

    @ViewBuilder
    private var glass: some View {
        switch surface {
        case .window:
            ZStack {
                VisualEffectBackground(
                    material: scheme == .dark ? .hudWindow : .underWindowBackground,
                    scheme: scheme
                )
                style.windowTint
            }
            .clipShape(shape)
        case .panel, .bar:
            ZStack {
                shape.fill(surface == .bar ? .regularMaterial : .ultraThinMaterial)
                shape.fill(style.panelTint)
                // Bright top edge, faint bottom edge: the light catching the glass.
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.22 : 0.7),
                            Color.white.opacity(scheme == .dark ? 0.04 : 0.15)
                        ],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            }
            .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.08), radius: 12, y: 4)
        }
    }
}

extension View {
    /// Paints a theme surface: solid colour for classic styles, blurred glass for glass styles.
    func themedSurface(_ surface: ThemeSurface, scheme: ColorScheme) -> some View {
        modifier(ThemedSurfaceModifier(surface: surface, scheme: scheme, shape: Rectangle()))
    }

    func themedSurface(_ surface: ThemeSurface, scheme: ColorScheme, radius: CGFloat) -> some View {
        modifier(ThemedSurfaceModifier(surface: surface, scheme: scheme, shape: Squircle(radius: radius)))
    }
}

// MARK: - Icon badge (macOS System Settings style)

/// A white SF Symbol on a coloured, softly lit squircle, like the icons in System Settings.
struct IconBadge: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.5, weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                ZStack {
                    Squircle(radius: size * 0.27).fill(color)
                    Squircle(radius: size * 0.27).fill(
                        LinearGradient(colors: [.white.opacity(0.28), .clear],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    Squircle(radius: size * 0.27)
                        .strokeBorder(Color.black.opacity(0.12), lineWidth: 0.5)
                }
            )
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
    }
}
