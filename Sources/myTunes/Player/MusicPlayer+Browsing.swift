import Foundation

/// What the UI shows: the sidebar folder tree and the song list for the
/// selected folder (with any custom song order applied).
extension MusicPlayer {

    // MARK: - Song list

    /// Songs for the Library screen: the selected folder (recursively), or all songs,
    /// in the user's custom order for that view.
    var displayedSongs: [Song] {
        let raw: [Song]
        if let url = selectedFolderURL {
            raw = songs.filter { $0.url.isInside(url) }
        } else {
            raw = songs
        }
        return applySongOrder(to: raw, key: displayedScopeKey)
    }

    /// The key under which the current view's custom song order is stored:
    /// the selected folder, or the library root for "All Songs".
    var displayedScopeKey: URL {
        selectedFolderURL ?? (folderURL ?? URL(fileURLWithPath: "/"))
    }

    var selectedFolderName: String? {
        guard let url = selectedFolderURL else { return nil }
        return url.lastPathComponent
    }

    /// Every song in `folder` and below (all songs if `folder` is the library root),
    /// in the user's custom order for that folder.
    func songsRecursivelyIn(_ folder: URL) -> [Song] {
        let raw = folder == folderURL ? songs : songs.filter { $0.url.isInside(folder) }
        return applySongOrder(to: raw, key: folder)
    }

    // MARK: - Folder tree

    /// The sidebar tree rooted at the library folder, or `nil` with no library.
    var tree: FolderNode? {
        guard let root = folderURL else { return nil }
        // Group songs and folders by parent once, so building the tree is linear in
        // songs + folders instead of songs × folders. The tree is rebuilt whenever the
        // player publishes (including playback progress), so this matters.
        var songsByParent: [String: [Song]] = [:]
        for song in songs {
            songsByParent[song.url.deletingLastPathComponent().path, default: []].append(song)
        }
        var foldersByParent: [String: [URL]] = [:]
        for folder in folders {
            foldersByParent[folder.deletingLastPathComponent().path, default: []].append(folder)
        }
        return buildNode(url: root, isRoot: true, songsByParent: songsByParent, foldersByParent: foldersByParent)
    }

    /// Immediate subfolders of `parent` (unordered).
    func subfolders(of parent: URL) -> [URL] {
        folders.filter { $0.deletingLastPathComponent().path == parent.path }
    }

    /// `candidates` in the user's saved order for `parent`; anything not in the
    /// saved order is appended alphabetically.
    func orderedChildren(of parent: URL, candidates: [URL]) -> [URL] {
        let saved = folderOrder[parent] ?? []
        let candidateSet = Set(candidates)
        var result: [URL] = []
        var seen = Set<URL>()
        for u in saved where candidateSet.contains(u) {
            result.append(u)
            seen.insert(u)
        }
        let leftover = candidates
            .filter { !seen.contains($0) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        result.append(contentsOf: leftover)
        return result
    }

    // MARK: - Internals

    private func buildNode(
        url: URL,
        isRoot: Bool,
        songsByParent: [String: [Song]],
        foldersByParent: [String: [URL]]
    ) -> FolderNode {
        let ordered = orderedChildren(of: url, candidates: foldersByParent[url.path] ?? [])
        let immediateSongs = (songsByParent[url.path] ?? [])
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        // Songs the user arranged in this folder keep that order in the sidebar too.
        let orderedSongs = applySongOrder(to: immediateSongs, key: url)
        return FolderNode(
            url: url,
            name: url.lastPathComponent,
            isRoot: isRoot,
            subfolders: ordered.map {
                buildNode(url: $0, isRoot: false, songsByParent: songsByParent, foldersByParent: foldersByParent)
            },
            songs: orderedSongs
        )
    }

    /// Puts songs listed in the saved order first (in that order), then the rest
    /// in their original order.
    private func applySongOrder(to list: [Song], key: URL) -> [Song] {
        guard let order = songOrder[key], !order.isEmpty else { return list }
        let byURL = Dictionary(list.map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [Song] = []
        var seen = Set<URL>()
        for u in order {
            if let s = byURL[u] {
                result.append(s)
                seen.insert(u)
            }
        }
        for s in list where !seen.contains(s.url) {
            result.append(s)
        }
        return result
    }
}
