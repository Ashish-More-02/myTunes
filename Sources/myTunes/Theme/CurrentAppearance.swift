import SwiftUI
#if PREMIUM
import MyTunesPro
#endif

/// The user's dark/light mode and window style, ready to use in any view:
///
///     @CurrentAppearance private var appearance
///     // appearance.scheme, appearance.style, appearance.select(...)
///
/// The view redraws when either preference changes and, in Pro builds, when the
/// license changes, so a Pro style turns off everywhere as soon as it's removed.
/// Always use this rather than reading the appearance preferences directly.
@MainActor
@propertyWrapper
struct CurrentAppearance: DynamicProperty {
    @AppStorage(PreferenceKeys.colorScheme) private var colorSchemeRaw: String = "dark"
    @AppStorage(PreferenceKeys.darkThemeStyle) private var darkStyleRaw: String = ThemeStyle.graphiteGlass.rawValue
    @AppStorage(PreferenceKeys.lightThemeStyle) private var lightStyleRaw: String = ThemeStyle.cream.rawValue
    #if PREMIUM
    @ObservedObject private var license = ProLicenseManager.shared
    #endif

    init() {}

    var wrappedValue: CurrentAppearance { self }

    var scheme: ColorScheme {
        get { colorSchemeRaw == "light" ? .light : .dark }
        nonmutating set { colorSchemeRaw = newValue == .light ? "light" : "dark" }
    }

    /// The style in use: the saved one, or the default if it can't be used.
    var style: ThemeStyle {
        ThemeStyle.resolve(scheme == .dark ? darkStyleRaw : lightStyleRaw, for: scheme)
    }

    /// Saves `style` and switches to the dark or light mode it belongs to.
    func select(_ style: ThemeStyle) {
        if style.isDark {
            darkStyleRaw = style.rawValue
        } else {
            lightStyleRaw = style.rawValue
        }
        scheme = style.isDark ? .dark : .light
    }
}
