import Foundation

/// The audio file types myTunes recognises when scanning and moving files.
enum AudioFormat {
    static let supportedExtensions: Set<String> = ["mp3", "m4a", "wav", "aac", "flac", "aiff", "aif"]

    /// Whether the file at `url` has a supported audio extension (case-insensitive).
    static func isSupported(_ url: URL) -> Bool {
        supportedExtensions.contains(url.pathExtension.lowercased())
    }
}
