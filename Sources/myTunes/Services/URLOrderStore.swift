import Foundation

/// Persists custom orderings as `[scope URL: [ordered item URLs]]` in `UserDefaults`.
///
/// Used for both user-defined folder order (keyed by parent folder) and song order
/// (keyed by the folder being viewed). Stored as `[String: [String]]` of file paths
/// so the plist stays human-readable.
enum URLOrderStore {
    /// Returns the saved map, or `nil` if nothing (or something unreadable) is stored.
    static func load(forKey key: String, from defaults: UserDefaults = .standard) -> [URL: [URL]]? {
        guard let dict = defaults.dictionary(forKey: key) as? [String: [String]] else { return nil }
        var result: [URL: [URL]] = [:]
        for (k, v) in dict {
            result[URL(fileURLWithPath: k)] = v.map { URL(fileURLWithPath: $0) }
        }
        return result
    }

    static func save(_ map: [URL: [URL]], forKey key: String, to defaults: UserDefaults = .standard) {
        var dict: [String: [String]] = [:]
        for (k, v) in map {
            dict[k.path] = v.map { $0.path }
        }
        defaults.set(dict, forKey: key)
    }
}
