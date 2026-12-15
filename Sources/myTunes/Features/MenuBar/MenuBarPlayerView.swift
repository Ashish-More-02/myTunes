import SwiftUI
import AppKit

/// The mini player shown from the menu-bar icon: artwork, song info, seek bar,
/// the same transport controls as the player bar, and shortcuts to open the
/// main window or quit.
///
/// Reuses `TransportControls` and `SeekBar`, so it costs nothing extra while
/// playing: position ticks only redraw the seek bar.
struct MenuBarPlayerView: View {
    @ObservedObject var player: MusicPlayer
    @AppStorage(PreferenceKeys.colorScheme) private var colorSchemeRaw: String = "dark"
    @AppStorage(PreferenceKeys.darkThemeStyle) private var darkStyleRaw: String = ThemeStyle.graphiteGlass.rawValue
    @AppStorage(PreferenceKeys.lightThemeStyle) private var lightStyleRaw: String = ThemeStyle.cream.rawValue

    private var scheme: ColorScheme {
        colorSchemeRaw == "light" ? .light : .dark
    }

    /// Same resolution as `ContentView`, so any themed surface in here matches the window.
    private var style: ThemeStyle {
        ThemeStyle.resolve(scheme == .dark ? darkStyleRaw : lightStyleRaw, for: scheme)
    }

    var body: some View {
        VStack(spacing: 14) {
            nowPlaying
            SeekBar(
                progress: player.progress,
                duration: player.currentSong?.duration,
                scheme: scheme,
                onSeek: { player.seek(to: $0) }
            )
            TransportControls(player: player, scheme: scheme)
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 320)
        // Same backdrop as the main window, so the panel follows the chosen theme
        // instead of showing the system's default menu material.
        .themedSurface(.window, scheme: scheme)
        .background(PanelAppearance(scheme: scheme))
        .environment(\.themeStyle, style)
        .preferredColorScheme(scheme)
        .animation(.easeInOut(duration: 0.25), value: style)
    }

    // MARK: - Pieces

    private var nowPlaying: some View {
        HStack(spacing: 12) {
            ArtworkView(url: player.currentSong?.url, size: 64)
            VStack(alignment: .leading, spacing: 3) {
                Text(player.currentSong?.title ?? "Nothing playing")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text(scheme))
                    .lineLimit(2)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }

    private var subtitle: String {
        guard let song = player.currentSong else { return "Pick a song in myTunes" }
        return [song.artist, song.album].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private var footer: some View {
        HStack {
            Button("Open myTunes", action: showMainWindow)
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
        }
    }

    // MARK: - Actions

    /// Brings the main window forward, or opens a new one if it was closed.
    ///
    /// The `WindowGroup` deliberately has no `id`: adding one changes the key macOS
    /// saves the window's size under, so users would lose their window size. Without
    /// an `id`, `openWindow` can't be used; a closed window is reopened the same way
    /// a Dock-icon click does it instead.
    private func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        let mainWindow = NSApp.windows.first {
            $0.identifier?.rawValue.contains("AppWindow") == true
                && ($0.isVisible || $0.isMiniaturized)
        }
        if let mainWindow {
            mainWindow.deminiaturize(nil)
            mainWindow.makeKeyAndOrderFront(nil)
        } else {
            _ = NSApp.delegate?.applicationShouldHandleReopen?(NSApp, hasVisibleWindows: false)
        }
    }
}

/// Sets the menu-bar panel's own `NSAppearance` to match the app's light / dark
/// setting. `.preferredColorScheme` alone doesn't reliably restyle a `MenuBarExtra`
/// panel once it exists, so system parts (slider, divider, material) would stay
/// on the old appearance after the theme is changed in Settings.
private struct PanelAppearance: NSViewRepresentable {
    let scheme: ColorScheme

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        // The view may not be in its window yet on the first pass.
        DispatchQueue.main.async {
            guard let window = view.window, window.appearance?.name != appearance?.name else { return }
            window.appearance = appearance
        }
    }
}
