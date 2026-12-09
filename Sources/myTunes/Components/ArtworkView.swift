import SwiftUI
import AppKit

/// Square album artwork for the song at `url`, or a branded gradient placeholder
/// with a music note while loading / when the song has none. Corner radius
/// scales with size.
///
/// Loads its own image through `ArtworkCache`, so it only redraws itself.
struct ArtworkView: View {
    let url: URL?
    let size: CGFloat

    /// The image loaded by `.task`, tagged with the URL it belongs to so a
    /// reused view never shows the previous song's cover.
    @State private var loaded: (url: URL, image: NSImage?)?

    private var image: NSImage? {
        guard let url else { return nil }
        if let loaded, loaded.url == url { return loaded.image }
        return ArtworkCache.shared.cachedImage(for: url)
    }

    private var cornerRadius: CGFloat {
        if size > 150 { return Theme.R.hero }
        if size > 100 { return Theme.R.xxl }
        if size > 40 { return Theme.R.md }
        return Theme.R.xs
    }

    private var iconScale: CGFloat {
        size > 100 ? 0.35 : 0.55
    }

    var body: some View {
        Group {
            if let img = image {
                Image(nsImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Theme.navy, Theme.slate],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * iconScale, weight: .bold))
                        .foregroundColor(Theme.amber.opacity(0.9))
                }
            }
        }
        .frame(width: size, height: size)
        .squircleClip(radius: cornerRadius)
        .task(id: url) {
            guard let url else { return }
            let img = await ArtworkCache.shared.image(for: url)
            loaded = (url, img)
        }
    }
}
