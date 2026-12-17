import SwiftUI

/// The Settings screen. Each group lives in its own file under `Sections/`.
struct SettingsView: View {
    @ObservedObject var player: MusicPlayer
    let updates: UpdateState
    let scheme: ColorScheme

    @Environment(\.openWindow) private var openWindow
    #if PREMIUM
    /// Showing the myTunes Pro page instead of the settings list.
    @State private var showingPro = false
    #endif

    var body: some View {
        #if PREMIUM
        if showingPro {
            ProFeaturesView(scheme: scheme) {
                withAnimation(.easeInOut(duration: 0.2)) { showingPro = false }
            }
            .transition(.move(edge: .trailing).combined(with: .opacity))
        } else {
            settingsList
                .transition(.move(edge: .leading).combined(with: .opacity))
        }
        #else
        settingsList
        #endif
    }

    private var settingsList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                #if PREMIUM
                ProSettingsSection(scheme: scheme) {
                    withAnimation(.easeInOut(duration: 0.2)) { showingPro = true }
                }
                #endif
                UpdatesSettingsSection(updates: updates, scheme: scheme)
                AppearanceSettingsSection(scheme: scheme)
                LibrarySettingsSection(player: player, scheme: scheme)
                PlaybackSettingsSection(player: player, scheme: scheme)
                KeyboardSettingsSection(scheme: scheme)
                AudioSettingsSection(scheme: scheme)
                AboutSettingsSection(scheme: scheme)
                featuresButton
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// ⓘ at the bottom: opens the feature list in its own window.
    private var featuresButton: some View {
        HStack(spacing: 6) {
            Spacer()
            Text("Show all features")
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText(scheme))
                .onTapGesture { openWindow(id: FeaturesWindowView.windowID) }
            ChromeButton(size: 32, scheme: scheme) {
                openWindow(id: FeaturesWindowView.windowID)
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .medium))
            }
            .help("Show all features")
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            LineIcon(systemName: "gearshape", size: 34, weight: .light)
                .foregroundColor(Theme.text(scheme))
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
