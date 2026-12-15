import Foundation

/// A dotted version number such as `3.1.0`, compared part by part (so `3.10.0` > `3.9.0`).
/// Missing parts count as zero: `3.1` == `3.1.0`.
struct AppVersion: Comparable, CustomStringConvertible {
    let parts: [Int]

    /// Parses `"3.1.0"` or a tag like `"v3.1.0"`. Anything after a part's leading
    /// digits is ignored (`"3.1.0-beta"` → 3.1.0). Returns `nil` if there are no digits.
    init?(_ string: String) {
        var text = string.trimmingCharacters(in: .whitespaces)
        if text.first == "v" || text.first == "V" { text.removeFirst() }
        let parsed = text.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) }
        guard let first = parsed.first, first != nil else { return nil }
        // Stop at the first part that isn't a number.
        parts = parsed.prefix(while: { $0 != nil }).map { $0! }
    }

    /// The running app's version, from `CFBundleShortVersionString` in Info.plist.
    /// `nil` when run with `swift run` (no Info.plist).
    static var current: AppVersion? {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init)
    }

    var description: String { parts.map(String.init).joined(separator: ".") }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        for i in 0..<max(lhs.parts.count, rhs.parts.count) {
            let l = i < lhs.parts.count ? lhs.parts[i] : 0
            let r = i < rhs.parts.count ? rhs.parts[i] : 0
            if l != r { return l < r }
        }
        return false
    }

    static func == (lhs: AppVersion, rhs: AppVersion) -> Bool {
        !(lhs < rhs) && !(rhs < lhs)
    }
}

/// The newest published release on GitHub.
struct ReleaseInfo: Equatable {
    /// The git tag, e.g. `v3.1.0`.
    let tag: String
    let version: AppVersion
    /// The release title, e.g. "myTunes v3.1.0 — Faster search".
    let title: String
    /// The release page, with the notes and the zip.
    let pageURL: URL
    /// The attached `myTunes-vX.Y.Z-macOS.zip`, if the release has one. Used by `UpdateInstaller`.
    let downloadURL: URL?
    /// Size of that zip in bytes, for download progress when the server doesn't send one.
    let downloadSize: Int64?
}

/// Asks GitHub for the latest myTunes release. With the zip download in
/// `UpdateInstaller`, the app's only network code.
///
/// It's a plain unauthenticated GET to the public Releases API: no account, no
/// identifiers, no cookies. Drafts and pre-releases are never returned by
/// `/releases/latest`, so beta builds don't prompt anyone.
enum UpdateChecker {
    static let latestReleaseURL = URL(string: "https://api.github.com/repos/Ashish-More-02/myTunes/releases/latest")!
    static let releasesPageURL = URL(string: "https://github.com/Ashish-More-02/myTunes/releases")!

    enum CheckError: LocalizedError {
        case badResponse(Int)
        case unreadableVersion(String)

        var errorDescription: String? {
            switch self {
            case .badResponse(403), .badResponse(429):
                return "GitHub is limiting requests. Try again in a little while."
            case .badResponse(404):
                return "No published release found."
            case .badResponse(let code):
                return "GitHub returned an error (\(code))."
            case .unreadableVersion(let tag):
                return "Couldn't read the version in tag \"\(tag)\"."
            }
        }
    }

    private struct GitHubRelease: Decodable {
        struct Asset: Decodable {
            let name: String
            let size: Int64
            let browser_download_url: URL
        }
        let tag_name: String
        let name: String?
        let html_url: URL
        let assets: [Asset]?
    }

    /// An ephemeral session: nothing stored on disk, no cookies.
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        return URLSession(configuration: config)
    }()

    static func fetchLatestRelease() async throws -> ReleaseInfo {
        var request = URLRequest(url: latestReleaseURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("myTunes", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw CheckError.badResponse(http.statusCode)
        }
        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
        guard let version = AppVersion(release.tag_name) else {
            throw CheckError.unreadableVersion(release.tag_name)
        }
        let title = release.name.flatMap { $0.isEmpty ? nil : $0 } ?? "myTunes \(release.tag_name)"
        // Prefer the zip named as in docs/RELEASING.md, else any zip.
        let zips = (release.assets ?? []).filter { $0.name.lowercased().hasSuffix(".zip") }
        let asset = zips.first { $0.name.hasSuffix("-macOS.zip") } ?? zips.first
        return ReleaseInfo(tag: release.tag_name, version: version, title: title, pageURL: release.html_url,
                           downloadURL: asset?.browser_download_url, downloadSize: asset?.size)
    }
}
