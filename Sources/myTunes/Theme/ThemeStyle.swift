import SwiftUI

/// The visual style within a colour scheme: a solid colour, or frosted glass that
/// shows the desktop through the window. Each scheme has its own set of styles;
/// the user's choice is stored separately for dark and light (see `PreferenceKeys`).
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
