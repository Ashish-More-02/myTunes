import SwiftUI

/// The Settings screen. Each group lives in its own file under `Sections/`.
struct SettingsView: View {
    @ObservedObject var player: MusicPlayer
    @Binding var colorSchemeRaw: String
    /// The style preference for the *current* scheme (dark and light are stored separately).
    @Binding var styleRaw: String
    let scheme: ColorScheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                AppearanceSettingsSection(colorSchemeRaw: $colorSchemeRaw, styleRaw: $styleRaw, scheme: scheme)
                LibrarySettingsSection(player: player, scheme: scheme)
                PlaybackSettingsSection(player: player, scheme: scheme)
                KeyboardSettingsSection(scheme: scheme)
                AudioSettingsSection(scheme: scheme)
                FeaturesSettingsSection(scheme: scheme)
                AboutSettingsSection(scheme: scheme)
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            IconBadge(systemName: "gearshape.fill", color: .gray, size: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text("Appearance, library, playback and more")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.secondaryText(scheme))
            }
        }
    }
}
