import Foundation
import AVFoundation
import AppKit

/// Reading song metadata (title, artist, album, duration) and artwork from audio files.
extension Song {
    /// Builds a `Song` from the embedded metadata of the file at `url`.
    ///
    /// Missing fields fall back to sensible defaults: the file name for the title
    /// and "Unknown Artist" for the artist.
    static func load(from url: URL) async -> Song {
        let asset = AVURLAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Unknown Artist"
        var album = ""
        var duration: TimeInterval = 0

        if let d = try? await asset.load(.duration).seconds, d.isFinite, !d.isNaN {
            duration = d
        }

        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                guard let key = item.commonKey?.rawValue else { continue }
                switch key {
                case "title":
                    if let v = try? await item.load(.stringValue), !v.isEmpty { title = v }
                case "artist":
                    if let v = try? await item.load(.stringValue), !v.isEmpty { artist = v }
                case "albumName":
                    if let v = try? await item.load(.stringValue) { album = v }
                default:
                    break
                }
            }
        }

        return Song(id: url, title: title, artist: artist, album: album, duration: duration)
    }

    /// Reads and decodes the first embedded artwork, off the main actor.
    ///
    /// The image is built here (in the background), exactly once, so the main
    /// thread never pays for decoding. It's returned in a `SendableImage` box
    /// because `NSImage` itself isn't `Sendable`.
    static func loadArtwork(from url: URL) async -> SendableImage? {
        let asset = AVURLAsset(url: url)
        guard let metadata = try? await asset.load(.commonMetadata) else { return nil }
        for item in metadata where item.commonKey?.rawValue == "artwork" {
            if let d = try? await item.load(.dataValue), let img = NSImage(data: d) {
                return SendableImage(image: img)
            }
        }
        return nil
    }
}

/// Carries a freshly decoded `NSImage` from a background task to the main actor.
///
/// Safe because the image is created, handed over once, and never mutated
/// afterwards; nothing else holds a reference to it while it crosses over.
struct SendableImage: @unchecked Sendable {
    let image: NSImage
}
