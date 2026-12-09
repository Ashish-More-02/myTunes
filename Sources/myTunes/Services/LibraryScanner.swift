import Foundation

/// Walks a music folder on disk and reports which audio files and subfolders it contains.
///
/// Pure file-system logic: no metadata loading, no UI, no state. Results are sorted
/// so that repeated scans of an unchanged folder produce identical output (this is
/// what lets `MusicPlayer.rescan()` detect "nothing changed").
enum LibraryScanner {
    struct Result {
        /// Supported audio files, sorted by file name.
        let songs: [URL]
        /// Every subfolder at any depth, sorted by full path.
        let folders: [URL]
    }

    /// Recursively scans `root`, skipping hidden files and package contents.
    static func scan(_ root: URL) -> Result {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return Result(songs: [], folders: []) }

        var songs: [URL] = []
        var folders: [URL] = []
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .isDirectoryKey])
            if values?.isDirectory == true {
                folders.append(fileURL)
            } else if values?.isRegularFile == true, AudioFormat.isSupported(fileURL) {
                songs.append(fileURL)
            }
        }
        songs.sort { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        return Result(songs: songs, folders: sortedByPath(folders))
    }

    /// Reconstructs the folder list from song locations alone (used right after
    /// loading the cached library, before a real scan has run).
    ///
    /// Only folders that contain at least one song (directly or deeper) are found.
    static func folders(containing songs: [Song], under root: URL) -> [URL] {
        var set = Set<URL>()
        for s in songs {
            var current = s.url.deletingLastPathComponent()
            while current.path.count > root.path.count {
                set.insert(current)
                let parent = current.deletingLastPathComponent()
                if parent.path == current.path { break }
                current = parent
            }
        }
        return sortedByPath(Array(set))
    }

    /// The canonical folder ordering used throughout the app.
    static func sortedByPath(_ folders: [URL]) -> [URL] {
        folders.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }
}
