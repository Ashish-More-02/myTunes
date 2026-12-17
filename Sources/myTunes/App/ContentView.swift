import SwiftUI

/// The window's root layout: sidebar on the left, the selected screen on the
/// right, and the player bar along the bottom. Reads the appearance
/// and pushes the theme style into the environment. The `MusicPlayer` is owned by
/// `MyTunesApp`, so it outlives this window.
/// Shows the full-window welcome guide instead until it is finished or skipped.
struct ContentView: View {
    @ObservedObject var player: MusicPlayer
    let updates: UpdateState
    @CurrentAppearance private var appearance
    @AppStorage(PreferenceKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var nav: NavItem = .library

    private var scheme: ColorScheme { appearance.scheme }
    private var style: ThemeStyle { appearance.style }

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                mainLayout
            } else {
                OnboardingView(player: player, scheme: scheme) {
                    withAnimation(.easeInOut(duration: 0.3)) { hasCompletedOnboarding = true }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            // People who set up a library before the guide existed don't need it.
            if player.folderURL != nil { hasCompletedOnboarding = true }
        }
        .themedSurface(.window, scheme: scheme)
        .environment(\.themeStyle, style)
        .animation(.easeInOut(duration: 0.25), value: style)
        .preferredColorScheme(scheme)
        .frame(minWidth: 1200, minHeight: 738)
        .windowEventMonitors(onSpacebar: { player.togglePlayPause() })
    }

    /// Sidebar, current screen and player bar.
    private var mainLayout: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                SidebarView(player: player, updates: updates, nav: $nav, scheme: scheme)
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
                            updates: updates,
                            scheme: scheme
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            PlayerBar(player: player, scheme: scheme)
                .frame(height: 92)
        }
    }
}
