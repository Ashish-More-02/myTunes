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

    // Onboarding
    /// `true` once the welcome guide has been finished or skipped. Setting it back
    /// to `false` (Settings → Library → Show Welcome Guide) shows the guide again.
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}
