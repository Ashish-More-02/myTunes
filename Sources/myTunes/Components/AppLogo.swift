import SwiftUI
import AppKit

/// The app's logo image from the bundle's Resources (copied in by `build_app.sh`).
///
/// When running via `swift run` there is no bundle resource, so `fallback` is shown.
struct AppLogo<Fallback: View>: View {
    @ViewBuilder var fallback: () -> Fallback

    static var imageName: String { "myTunes_app_image_final" }

    var body: some View {
        if let logo = NSImage(named: Self.imageName) {
            Image(nsImage: logo)
                .resizable()
                .scaledToFit()
        } else {
            fallback()
        }
    }
}
