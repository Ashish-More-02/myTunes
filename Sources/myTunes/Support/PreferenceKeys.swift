import Foundation

/// Every `UserDefaults` / `@AppStorage` key the app uses, in one place.
///
/// ⚠️ These strings are persisted on users' machines. Renaming one silently
/// resets that setting for everyone, so treat them as a stable contract.
enum PreferenceKeys {
    // Appearance
    static let colorScheme = "colorScheme"
    static let darkThemeStyle = "darkThemeStyle"
    static let lightThemeStyle = "lightThemeStyle"

    // Library browsing
    static let selectedFolderURL = "selectedFolderURL"
    static let folderOrder = "folderOrder"
    static let songOrder = "songOrder"

    // Playback
    static let defaultVolume = "defaultVolume"
    /// `Bool`, shuffle on/off.
    static let shuffleEnabled = "shuffleEnabled"
    /// `RepeatMode.rawValue`: `"off"`, `"all"` or `"one"`.
    static let repeatMode = "repeatMode"
    /// `Bool`, default `true`: restore the queue and position at launch (`playback.json`).
    static let resumePlaybackEnabled = "resumePlaybackEnabled"
    /// `Bool`, default `true`: show the mini player in the menu bar.
    static let showMenuBarPlayer = "showMenuBarPlayer"

    // Updates
    /// `Bool`, default `false`: check GitHub for a newer release at launch and daily.
    static let autoCheckForUpdates = "autoCheckForUpdates"
    /// `String`, a release tag like `"v3.1.0"` whose sidebar notice the user dismissed.
    static let skippedUpdateVersion = "skippedUpdateVersion"
    /// `Date` of the last successful update check, so the daily check survives relaunches.
    static let lastUpdateCheck = "lastUpdateCheck"

    // Onboarding
    /// `true` once the welcome guide has been finished or skipped. Setting it back
    /// to `false` (Settings → Library → Show Welcome Guide) shows the guide again.
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}
