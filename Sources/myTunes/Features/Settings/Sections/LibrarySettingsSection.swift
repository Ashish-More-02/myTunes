import SwiftUI

/// Library stats, auto-detect toggle, the welcome guide, and Forget / Choose / Rescan actions.
struct LibrarySettingsSection: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @AppStorage(PreferenceKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false

    var body: some View {
        SettingsGroup("Library", scheme: scheme) {
            SettingsInfoRow(icon: "folder.fill", color: .blue, title: "Music folder",
                            value: player.folderURL?.path ?? "Not selected", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "music.note", color: Theme.musicPink, title: "Songs",
                            value: "\(player.songs.count)", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "rectangle.stack.fill", color: .orange, title: "Folders",
                            value: "\(player.folders.count)", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "internaldrive.fill", color: .gray, title: "Cache file",
                            value: LibraryStore.shared.storagePath, scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "arrow.triangle.2.circlepath", color: .green,
                        title: "Auto-detect new files",
                        subtitle: "Rescans when songs are added to or removed from the folder",
                        scheme: scheme) {
                Toggle("", isOn: $player.autoWatchEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "sparkles", color: .purple,
                        title: "Welcome guide",
                        subtitle: "Walks you through choosing a music folder and using myTunes",
                        scheme: scheme) {
                Button("Show Guide") {
                    withAnimation(.easeInOut(duration: 0.25)) { hasCompletedOnboarding = false }
                }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
            }
            SettingsDivider(scheme: scheme)
            SettingsButtonRow {
                Button("Forget Library") { player.forgetLibrary() }
                    .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                    .disabled(player.folderURL == nil)
                Button("Choose Different Folder…") { player.pickFolder() }
                    .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                Button("Rescan Now") { Task { await player.rescan() } }
                    .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
                    .disabled(player.folderURL == nil)
            }
        }
    }
}
