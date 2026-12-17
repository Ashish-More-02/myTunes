import SwiftUI

/// Library stats, auto-detect toggle, the welcome guide, and Forget / Choose / Rescan actions.
struct LibrarySettingsSection: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @AppStorage(PreferenceKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false

    var body: some View {
        SettingsGroup("Library", scheme: scheme) {
            SettingsInfoRow(icon: "folder", title: "Music folder",
                            value: player.folderURL?.path ?? "Not selected", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "music.note", title: "Songs",
                            value: "\(player.songs.count)", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "rectangle.stack", title: "Folders",
                            value: "\(player.folders.count)", scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsInfoRow(icon: "internaldrive", title: "Cache file",
                            value: LibraryStore.shared.storagePath, scheme: scheme)
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "arrow.triangle.2.circlepath",
                        title: "Auto-detect new files",
                        subtitle: "Rescans when songs are added to or removed from the folder",
                        scheme: scheme) {
                Toggle("", isOn: $player.autoWatchEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "sparkles",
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
