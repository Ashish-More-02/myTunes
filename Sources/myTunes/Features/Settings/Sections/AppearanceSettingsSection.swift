import SwiftUI

/// Dark/light mode and the solid/glass style for the current mode.
struct AppearanceSettingsSection: View {
    @Binding var colorSchemeRaw: String
    @Binding var styleRaw: String
    let scheme: ColorScheme

    var body: some View {
        SettingsGroup("Appearance", scheme: scheme) {
            SettingsRow(icon: "circle.lefthalf.filled", color: .indigo,
                        title: "Theme", subtitle: "Choose dark or light mode",
                        scheme: scheme) {
                SquircleSegmented(
                    selection: $colorSchemeRaw,
                    options: [
                        (value: "dark", label: "Dark", icon: "moon.fill"),
                        (value: "light", label: "Light", icon: "sun.max.fill")
                    ],
                    scheme: scheme
                )
                .frame(width: 240)
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "drop.fill", color: .cyan,
                        title: "Style",
                        subtitle: scheme == .dark
                            ? "Solid blue, or frosted glass that shows your desktop"
                            : "Solid cream, or frosted glass that shows your desktop",
                        scheme: scheme) {
                SquircleSegmented(
                    selection: Binding(
                        get: { ThemeStyle.resolve(styleRaw, for: scheme) },
                        set: { styleRaw = $0.rawValue }
                    ),
                    options: ThemeStyle.options(for: scheme).map {
                        (value: $0, label: $0.label, icon: Optional($0.icon))
                    },
                    scheme: scheme
                )
                .frame(width: scheme == .dark ? 440 : 300)
            }
        }
    }
}
