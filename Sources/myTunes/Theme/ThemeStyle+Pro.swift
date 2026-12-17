#if PREMIUM
import MyTunesPro
import SwiftUI

/// Pro builds only: the extra styles from the MyTunesPro package, turned into
/// `ThemeStyle`s so they're drawn exactly like the built-in ones.
extension ThemeStyle {
    init(_ pro: ProTheme) {
        self.init(id: pro.id, label: pro.name, icon: pro.icon, isDark: pro.isDark, isGlass: pro.isGlass,
                  window: pro.window, panel: pro.panel, bar: pro.bar, isPro: true)
    }

    /// Every Pro style, dark ones first, as shown on the Pro page.
    /// Built once: `resolve` looks styles up on every redraw.
    static let proStyles: [ThemeStyle] = ProTheme.all.map { ThemeStyle($0) }

    /// The Pro styles for `scheme`.
    static func proOptions(for scheme: ColorScheme) -> [ThemeStyle] {
        proStyles.filter { $0.isDark == (scheme == .dark) }
    }

    @MainActor
    static var proUnlocked: Bool { ProLicenseManager.shared.isUnlocked }
}
#endif
