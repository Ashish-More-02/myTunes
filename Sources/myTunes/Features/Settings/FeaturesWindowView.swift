import SwiftUI

/// The "Features" window, opened from the ⓘ button at the bottom of Settings.
/// A plain list of what myTunes can do, with monochrome blue symbols.
/// Reads the appearance prefs itself, like the menu-bar player, so it matches the main window.
struct FeaturesWindowView: View {
    /// The `Window` scene id in `MyTunesApp`, used with `openWindow(id:)`.
    static let windowID = "features"

    @AppStorage(PreferenceKeys.colorScheme) private var colorSchemeRaw: String = "dark"
    @AppStorage(PreferenceKeys.darkThemeStyle) private var darkStyleRaw: String = ThemeStyle.graphiteGlass.rawValue
    @AppStorage(PreferenceKeys.lightThemeStyle) private var lightStyleRaw: String = ThemeStyle.cream.rawValue

    private var scheme: ColorScheme {
        colorSchemeRaw == "light" ? .light : .dark
    }

    private var style: ThemeStyle {
        ThemeStyle.resolve(scheme == .dark ? darkStyleRaw : lightStyleRaw, for: scheme)
    }

    private static let features: [(icon: String, text: String)] = [
        ("sparkles", "Welcome guide to set up your library"),
        ("folder.fill", "Expandable folder tree in the sidebar"),
        ("hand.draw.fill", "Drag songs between folders: files move on disk"),
        ("square.and.arrow.down.fill", "Drop audio files from Finder onto a folder"),
        ("folder.fill.badge.plus", "Create and reorder folders inline"),
        ("magnifyingglass", "Recursive scanning across subfolders"),
        ("forward.end.fill", "Auto-advance through your queue"),
        ("shuffle", "Shuffle and repeat (all or one)"),
        ("menubar.rectangle", "Mini player in the menu bar"),
        ("airpodspro", "Media keys, AirPods and Control Center"),
        ("clock.arrow.circlepath", "Resume where you left off"),
        ("photo.fill", "Embedded album artwork and ID3 metadata"),
        ("playpause.fill", "Play, pause, previous, next, seek and volume"),
        ("keyboard.fill", "Spacebar for quick play / pause"),
        ("eye.fill", "Watches your folder for new songs"),
        ("externaldrive.fill", "Remembers your library across launches"),
        ("circle.lefthalf.filled", "Dark and light themes with glass styles"),
        ("arrow.down.circle.fill", "Optional check for new versions on GitHub"),
        ("lock.fill", "No telemetry: works fully offline")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Features")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(Theme.text(scheme))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible())],
                      alignment: .leading, spacing: 14) {
                ForEach(Self.features, id: \.text) { f in
                    HStack(spacing: 12) {
                        Image(systemName: f.icon)
                            .font(.system(size: 15, weight: .medium))
                            .symbolRenderingMode(.monochrome)
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        Text(f.text)
                            .font(.system(size: 14))
                            .foregroundColor(Theme.text(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(28)
        .frame(width: 640, alignment: .leading)
        .themedSurface(.window, scheme: scheme)
        .environment(\.themeStyle, style)
        .preferredColorScheme(scheme)
    }
}
