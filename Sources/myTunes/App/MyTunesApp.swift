import SwiftUI

@main
struct MyTunesApp: App {
    /// The one `MusicPlayer`, shared by the main window and the menu-bar player.
    /// Owned here (not by the window) so music keeps playing when the window is closed.
    ///
    /// Held in `@State`, not `@StateObject`, on purpose: the app's `body` doesn't
    /// need to observe it, and `@StateObject` would rebuild every scene each time
    /// the player publishes. The views below observe it themselves.
    @State private var player = MusicPlayer()
    /// Update-check state, shared by the window and the app menu. `@State` for the same reason.
    @State private var updates = UpdateState()
    @AppStorage(PreferenceKeys.showMenuBarPlayer) private var showMenuBarPlayer = true

    init() {
        // Show `.help(...)` tooltips after 1 s instead of the slower system default,
        // so icon-only buttons (shuffle, repeat, …) explain themselves quickly.
        // Registered (not set), so nothing is written to the user's defaults.
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": 1000])
    }

    var body: some Scene {
        WindowGroup("myTunes") {
            ContentView(player: player, updates: updates)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { updates.checkFromMenu() }
            }
        }

        Window("Features", id: FeaturesWindowView.windowID) {
            FeaturesWindowView()
        }
        .windowResizability(.contentSize)

        MenuBarExtra(isInserted: $showMenuBarPlayer) {
            MenuBarPlayerView(player: player)
        } label: {
            Image(nsImage: MenuBarIcon.image)
        }
        .menuBarExtraStyle(.window)
    }
}
