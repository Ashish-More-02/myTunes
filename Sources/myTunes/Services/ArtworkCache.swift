import AppKit

/// In-memory cache of album artwork, keyed by song file URL.
///
/// Artwork is deliberately kept *out* of `MusicPlayer`'s published state: each
/// `ArtworkView` asks this cache for its own image, so loading one cover only
/// redraws that one image view, not the whole window.
///
/// - Each file is read at most once per launch (misses are cached too).
/// - Concurrent requests for the same song share one load.
/// - Reading and decoding happen off the main thread (`Song.loadArtwork`).
@MainActor
final class ArtworkCache {
    static let shared = ArtworkCache()

    /// `.some(nil)` means "this file has no artwork" so we don't look again.
    private var images: [URL: NSImage?] = [:]
    private var inFlight: [URL: Task<SendableImage?, Never>] = [:]

    private init() {}

    /// Returns the image immediately if it's already loaded (no waiting, no flash).
    func cachedImage(for url: URL) -> NSImage? {
        images[url] ?? nil
    }

    /// Returns the artwork for `url`, loading it in the background on first request.
    func image(for url: URL) async -> NSImage? {
        if let cached = images[url] { return cached }
        if let running = inFlight[url] { return await running.value?.image }

        // Song.loadArtwork is nonisolated, so the file read + decode run off the main thread.
        let task = Task { await Song.loadArtwork(from: url) }
        inFlight[url] = task
        let image = await task.value?.image
        inFlight[url] = nil
        images[url] = .some(image)
        return image
    }
}
