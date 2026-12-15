import SwiftUI

// Read-only informational settings groups: Keyboard, Audio, Features and About.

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

struct FeaturesSettingsSection: View {
    let scheme: ColorScheme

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
        ("lock.fill", "Offline only: no network, no telemetry")
    ]

    var body: some View {
        SettingsGroup("Features", scheme: scheme) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible())],
                      alignment: .leading, spacing: 14) {
                ForEach(Self.features, id: \.text) { f in
                    HStack(spacing: 12) {
                        IconBadge(systemName: f.icon, color: .green, size: 24)
                        Text(f.text)
                            .font(.system(size: 14))
                            .foregroundColor(Theme.text(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.vertical, 16)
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
