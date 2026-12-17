import SwiftUI

/// Dark/light mode and the solid/glass style for the current mode. While a Pro
/// style is in use, an extra row names it; Pro styles are chosen on the Pro page.
struct AppearanceSettingsSection: View {
    let scheme: ColorScheme
    @CurrentAppearance private var appearance

    var body: some View {
        SettingsGroup("Appearance", scheme: scheme) {
            SettingsRow(icon: "circle.lefthalf.filled",
                        title: "Theme", subtitle: "Choose dark or light mode",
                        scheme: scheme) {
                SquircleSegmented(
                    selection: Binding(
                        get: { appearance.scheme },
                        set: { appearance.scheme = $0 }
                    ),
                    options: [
                        (value: .dark, label: "Dark", icon: "moon"),
                        (value: .light, label: "Light", icon: "sun.max")
                    ],
                    scheme: scheme
                )
                .frame(width: 240)
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "drop",
                        title: "Style",
                        subtitle: scheme == .dark
                            ? "Solid blue, or frosted glass that shows your desktop"
                            : "Solid cream, or frosted glass that shows your desktop",
                        scheme: scheme) {
                SquircleSegmented(
                    selection: Binding(
                        get: { appearance.style },
                        set: { appearance.select($0) }
                    ),
                    options: ThemeStyle.options(for: scheme).map {
                        (value: $0, label: $0.label, icon: Optional($0.icon))
                    },
                    scheme: scheme
                )
                .frame(width: scheme == .dark ? 440 : 300)
            }
            if appearance.style.isPro {
                SettingsDivider(scheme: scheme)
                proStyleRow
            }
        }
    }

    /// Information only: which Pro style is in use.
    private var proStyleRow: some View {
        SettingsRow(icon: "sparkles",
                    title: "Pro style",
                    subtitle: "You're using a Pro style. Change it on the myTunes Pro page",
                    scheme: scheme) {
            HStack(spacing: 6) {
                Image(systemName: appearance.style.icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(appearance.style.label)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(Theme.accent(scheme))
            .fixedSize()
        }
    }
}
