import SwiftUI

/// The default volume applied at launch, with save/apply shortcuts, plus the
/// "Resume where you left off" and menu-bar player toggles.
struct PlaybackSettingsSection: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    /// Read by `MusicPlayer.loadDefaultVolume()` at launch.
    @AppStorage(PreferenceKeys.defaultVolume) private var defaultVolume: Double = 0.8
    /// Read by `MyTunesApp` to insert / remove the menu-bar player.
    @AppStorage(PreferenceKeys.showMenuBarPlayer) private var showMenuBarPlayer = true

    var body: some View {
        SettingsGroup("Playback", scheme: scheme) {
            SettingsRow(icon: "speaker.wave.2.fill", color: .purple,
                        title: "Default volume",
                        subtitle: "Applied each time the app launches",
                        scheme: scheme) {
                volumeSlider
            }
            SettingsDivider(scheme: scheme)
            SettingsButtonRow {
                Button("Save Current as Default") { defaultVolume = Double(player.volume) }
                    .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                Button("Apply Now") { player.volume = Float(defaultVolume) }
                    .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "clock.arrow.circlepath", color: .orange,
                        title: "Resume where you left off",
                        subtitle: "Reopens your queue and last song at the same spot, paused",
                        scheme: scheme) {
                Toggle("", isOn: $player.resumePlaybackEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "menubar.rectangle", color: .blue,
                        title: "Menu bar player",
                        subtitle: "Control playback from the menu bar, even with the window closed",
                        scheme: scheme) {
                Toggle("", isOn: $showMenuBarPlayer)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

    private var volumeSlider: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText(scheme))
            Slider(value: $defaultVolume, in: 0...1)
                .tint(Theme.accent(scheme))
                .frame(width: 180)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText(scheme))
            Text("\(Int(defaultVolume * 100))%")
                .font(.system(size: 14, weight: .medium).monospacedDigit())
                .foregroundColor(Theme.text(scheme))
                .frame(width: 44, alignment: .trailing)
        }
    }
}
