import SwiftUI

// Read-only informational settings groups: Keyboard, Audio and About.
// The feature list lives in its own window: see `FeaturesWindowView`.

struct KeyboardSettingsSection: View {
    let scheme: ColorScheme

    var body: some View {
        SettingsGroup("Keyboard", scheme: scheme) {
            SettingsRow(icon: "keyboard.fill", color: .gray, title: "Play / Pause", scheme: scheme) {
                Keycap(text: "Space", scheme: scheme)
            }
        }
    }
}

struct AudioSettingsSection: View {
    let scheme: ColorScheme

    var body: some View {
        SettingsGroup("Audio", scheme: scheme) {
            SettingsInfoRow(icon: "waveform", color: .red, title: "Engine",
                            value: "AVFoundation · AVAudioPlayer", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "hifispeaker.fill", color: .teal, title: "Playback quality",
                            value: "Lossless, original bitrate", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "doc.richtext.fill", color: .orange, title: "Supported formats",
                            value: "mp3, m4a, aac, wav, aiff, flac", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "speaker.wave.3.fill", color: .blue, title: "Output device",
                            value: "System default", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "slider.horizontal.3", color: .gray, title: "Sample rate / bit depth",
                            value: "Inherited from source file", scheme: scheme)
        }
    }
}

struct AboutSettingsSection: View {
    let scheme: ColorScheme

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
    }
    private var appBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
    }

    var body: some View {
        SettingsGroup("About", scheme: scheme) {
            aboutCard
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "desktopcomputer", color: .blue, title: "Platform",
                            value: "macOS 13.0 or later", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "hammer.fill", color: .gray, title: "Built with",
                            value: "SwiftUI · AVFoundation · FSEvents", scheme: scheme)
        }
    }

    private var aboutCard: some View {
        HStack(spacing: 18) {
            AppLogo {
                IconBadge(systemName: "music.note", color: Theme.musicPink, size: 64)
            }
            .frame(width: 64, height: 64)
            .squircleClip(radius: 15)
            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("myTunes")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text("Bring Your Own Music")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.secondaryText(scheme))
                Text("Version \(appVersion) (\(appBuild))")
                    .font(.system(size: 13).monospacedDigit())
                    .foregroundColor(Theme.secondaryText(scheme))
                    .textSelection(.enabled)
            }
            Spacer()
        }
        .padding(.vertical, 16)
    }
}
