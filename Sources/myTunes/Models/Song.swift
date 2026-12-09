import Foundation

/// A single audio file in the library.
///
/// Identity is the file URL: two `Song`s are equal when they point at the same file,
/// regardless of metadata.
///
/// Album artwork is not part of the model: views load it on demand through
/// `ArtworkCache`, so loading a cover never republishes the song list.
struct Song: Identifiable, Hashable, Codable {
    let id: URL
    var url: URL { id }
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval

    init(id: URL, title: String, artist: String, album: String, duration: TimeInterval) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }

    // MARK: - Derived copies

    /// The same song (metadata kept) living at a new file location.
    func relocated(to url: URL) -> Song {
        Song(id: url, title: title, artist: artist, album: album, duration: duration)
    }

    // MARK: - Equatable / Hashable (by file URL only)

    static func == (lhs: Song, rhs: Song) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id, title, artist, album, duration
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(URL.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.artist = try c.decode(String.self, forKey: .artist)
        self.album = try c.decode(String.self, forKey: .album)
        self.duration = try c.decode(TimeInterval.self, forKey: .duration)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(artist, forKey: .artist)
        try c.encode(album, forKey: .album)
        try c.encode(duration, forKey: .duration)
    }
}
