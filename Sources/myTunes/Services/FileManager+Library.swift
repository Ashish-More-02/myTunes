import Foundation

/// Small file-system helpers used by library operations (moving, dropping, creating).
extension FileManager {
    /// `~/Library/Application Support/myTunes`, created if it doesn't exist yet.
    /// Holds `library.json` and `playback.json`.
    var myTunesSupportDirectory: URL {
        let base = urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("myTunes", isDirectory: true)
        try? createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// `true` if something exists at `url` and it is a directory.
    func isExistingDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        return fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue
    }

    /// `true` if something exists at `url` and it is *not* a directory.
    func isExistingFile(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        return fileExists(atPath: url.path, isDirectory: &isDir) && !isDir.boolValue
    }

    /// A URL inside `folder` named `filename` that does not exist yet.
    ///
    /// If the name is taken, appends " (1)", " (2)", … before the extension,
    /// the way Finder does: `Song.mp3` → `Song (1).mp3`. Pass `splittingExtension: false`
    /// for folder names with dots (`myTunes 3.1.0` → `myTunes 3.1.0 (1)`).
    func uniqueDestination(in folder: URL, filename: String, splittingExtension: Bool = true) -> URL {
        var candidate = folder.appendingPathComponent(filename)
        if !fileExists(atPath: candidate.path) { return candidate }
        let base = splittingExtension ? (filename as NSString).deletingPathExtension : filename
        let ext = splittingExtension ? (filename as NSString).pathExtension : ""
        var n = 1
        while true {
            let name = ext.isEmpty ? "\(base) (\(n))" : "\(base) (\(n)).\(ext)"
            candidate = folder.appendingPathComponent(name)
            if !fileExists(atPath: candidate.path) { return candidate }
            n += 1
        }
    }
}

extension URL {
    /// `true` if `self` is `folder` itself or anything nested inside it.
    func isSameOrInside(_ folder: URL) -> Bool {
        path == folder.path || path.hasPrefix(folder.path + "/")
    }

    /// `true` if `self` is nested somewhere inside `folder` (not `folder` itself).
    func isInside(_ folder: URL) -> Bool {
        path.hasPrefix(folder.path + "/")
    }
}
