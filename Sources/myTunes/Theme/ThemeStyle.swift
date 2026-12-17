import SwiftUI

/// The visual style within a colour scheme: a solid colour, or frosted glass that
/// shows the desktop through the window. Each scheme has its own set of styles;
/// the user's choice is stored separately for dark and light (see `PreferenceKeys`).
///
/// A struct rather than an enum so that Pro builds can add styles from the
/// MyTunesPro package (see `ThemeStyle+Pro.swift`).
struct ThemeStyle: Identifiable {
    /// Saved in UserDefaults: never rename one, or users lose their choice.
    let id: String
    let label: String
    let icon: String
    let isDark: Bool
    let isGlass: Bool
    /// Solid: the window's fill. Glass: colour laid over the blurred desktop so text stays readable.
    let window: Color
    /// Floating panels (sidebar, cards). Solid: fill. Glass: tint over the material.
    let panel: Color
    /// The player bar. Solid: fill. Glass: tint over the material.
    let bar: Color
    /// Only usable with a myTunes Pro license.
    var isPro = false

    var rawValue: String { id }

    // MARK: - Built-in styles

    static let blue = ThemeStyle(
        id: "blue", label: "Blue", icon: "square", isDark: true, isGlass: false,
        window: Theme.darkBg, panel: Theme.navy.opacity(0.85), bar: Theme.navy)
    static let blueGlass = ThemeStyle(
        id: "blueGlass", label: "Blue Glass", icon: "drop", isDark: true, isGlass: true,
        window: Theme.darkBg.opacity(0.63), panel: Theme.navy.opacity(0.42), bar: Theme.navy.opacity(0.42))
    static let graphiteGlass = ThemeStyle(
        id: "graphiteGlass", label: "Graphite Glass", icon: "drop", isDark: true, isGlass: true,
        window: Color.black.opacity(0.44), panel: Color.white.opacity(0.07), bar: Color.white.opacity(0.07))
    static let cream = ThemeStyle(
        id: "cream", label: "Cream", icon: "square", isDark: false, isGlass: false,
        window: Theme.cream, panel: Color.white.opacity(0.5), bar: Color.white.opacity(0.7))
    static let frostGlass = ThemeStyle(
        id: "frostGlass", label: "Frost Glass", icon: "drop", isDark: false, isGlass: true,
        window: Theme.cream.opacity(0.54), panel: Color.white.opacity(0.42), bar: Color.white.opacity(0.42))

    static let builtIn: [ThemeStyle] = [blue, blueGlass, graphiteGlass, cream, frostGlass]

    // MARK: - Choosing

    /// The free styles for `scheme`, in picker order.
    static func options(for scheme: ColorScheme) -> [ThemeStyle] {
        builtIn.filter { $0.isDark == (scheme == .dark) }
    }

    static func defaultStyle(for scheme: ColorScheme) -> ThemeStyle {
        scheme == .dark ? .graphiteGlass : .cream
    }

    /// Returns the stored style if it belongs to `scheme` and may be used,
    /// otherwise that scheme's default. (A Pro style falls back to the default
    /// when there's no valid license, e.g. after "Remove License".)
    @MainActor
    static func resolve(_ raw: String, for scheme: ColorScheme) -> ThemeStyle {
        if let s = options(for: scheme).first(where: { $0.id == raw }) { return s }
        #if PREMIUM
        if let s = proOptions(for: scheme).first(where: { $0.id == raw }), proUnlocked { return s }
        #endif
        return defaultStyle(for: scheme)
    }
}

extension ThemeStyle: Hashable {
    static func == (a: ThemeStyle, b: ThemeStyle) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - Environment

private struct ThemeStyleKey: EnvironmentKey {
    static let defaultValue: ThemeStyle = .graphiteGlass
}

extension EnvironmentValues {
    var themeStyle: ThemeStyle {
        get { self[ThemeStyleKey.self] }
        set { self[ThemeStyleKey.self] = newValue }
    }
}
