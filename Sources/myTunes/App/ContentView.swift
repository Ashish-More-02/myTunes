import SwiftUI

/// The window's root layout: sidebar on the left, the selected screen on the
/// right, and the player bar along the bottom. Owns the `MusicPlayer` and the
/// appearance preferences, and pushes the theme style into the environment.
struct ContentView: View {
    @StateObject private var player = MusicPlayer()
    @AppStorage(PreferenceKeys.colorScheme) private var colorSchemeRaw: String = "dark"
    @AppStorage(PreferenceKeys.darkThemeStyle) private var darkStyleRaw: String = ThemeStyle.graphiteGlass.rawValue
    @AppStorage(PreferenceKeys.lightThemeStyle) private var lightStyleRaw: String = ThemeStyle.cream.rawValue
    @State private var nav: NavItem = .library

    private var scheme: ColorScheme {
        colorSchemeRaw == "light" ? .light : .dark
    }

    private var style: ThemeStyle {
        ThemeStyle.resolve(scheme == .dark ? darkStyleRaw : lightStyleRaw, for: scheme)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                SidebarView(player: player, nav: $nav, scheme: scheme)
                    .frame(width: 280)

                Group {
                    switch nav {
                    case .library:
                        LibraryView(player: player, scheme: scheme)
                    case .queue:
                        QueueView(player: player, scheme: scheme)
                    case .settings:
                        SettingsView(
                            player: player,
                            colorSchemeRaw: $colorSchemeRaw,
                            styleRaw: scheme == .dark ? $darkStyleRaw : $lightStyleRaw,
                            scheme: scheme
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            PlayerBar(player: player, scheme: scheme)
                .frame(height: 92)
        }
        .themedSurface(.window, scheme: scheme)
        .environment(\.themeStyle, style)
        .animation(.easeInOut(duration: 0.25), value: style)
        .preferredColorScheme(scheme)
        .frame(minWidth: 1200, minHeight: 738)
        .windowEventMonitors(onSpacebar: { player.togglePlayPause() })
    }
}
