import SwiftUI

@main
struct MyTunesApp: App {
    init() {
        // Show `.help(...)` tooltips after 1 s instead of the slower system default,
        // so icon-only buttons (shuffle, repeat, …) explain themselves quickly.
        // Registered (not set), so nothing is written to the user's defaults.
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": 1000])
    }

    var body: some Scene {
        WindowGroup("myTunes") {
            ContentView()
        }
        .windowResizability(.contentMinSize)
    }
}
