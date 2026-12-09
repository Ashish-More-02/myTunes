import SwiftUI

/// Design tokens: brand palette, corner radii and scheme-aware semantic colours.
///
/// Views should ask for semantic colours (`Theme.text(scheme)`, `Theme.accent(scheme)`)
/// rather than raw palette colours, so dark/light mode stays consistent.
/// Surface backgrounds (solid vs glass) live in `ThemedSurface.swift`.
enum Theme {

    // MARK: - Brand palette

    static let navy = Color(red: 26/255, green: 50/255, blue: 99/255)
    static let slate = Color(red: 84/255, green: 119/255, blue: 146/255)
    static let amber = Color(red: 250/255, green: 185/255, blue: 91/255)
    static let cream = Color(red: 232/255, green: 226/255, blue: 219/255)
    static let coffee = Color(red: 78/255, green: 52/255, blue: 36/255)

    static let darkBg = Color(red: 10/255, green: 20/255, blue: 40/255)

    // MARK: - Icon tints

    /// Pink-red used for the Library / music icons (Apple Music style).
    static let musicPink = Color(red: 0.98, green: 0.24, blue: 0.35)
    /// Blue used for folder icons in the sidebar tree.
    static let folderBlue = Color(red: 0.35, green: 0.65, blue: 0.98)

    // MARK: - Corner radii

    enum R {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 9
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let hero: CGFloat = 28
    }

    // MARK: - Semantic colours

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? amber : coffee
    }

    /// Text/icon colour drawn on top of an `accent` fill.
    static func onAccent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? navy : cream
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

// MARK: - Motion

extension Animation {
    /// Used when the user moves a song or queue item up/down.
    static let listReorder: Animation = .easeInOut(duration: 0.18)
}
