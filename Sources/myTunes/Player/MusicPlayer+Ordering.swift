import Foundation

/// User-defined ordering of sidebar folders and of songs in each folder.
/// Orders are persisted immediately; files on disk are never renamed.
extension MusicPlayer {

    // MARK: - Folder order

    /// Moves `source` to sit right after `target`. Both must share the same parent.
    func reorderFolder(_ source: URL, after target: URL) {
        let parent = source.deletingLastPathComponent()
        guard parent.path == target.deletingLastPathComponent().path,
              source.path != target.path else { return }
        var order = currentFolderOrder(in: parent)
        guard let srcIdx = order.firstIndex(of: source) else { return }
        order.remove(at: srcIdx)
        guard let tgtIdx = order.firstIndex(of: target) else { return }
        order.insert(source, at: tgtIdx + 1)
        setFolderOrder(order, in: parent)
    }

    func moveFolderUp(_ folder: URL) {
        let parent = folder.deletingLastPathComponent()
        var order = currentFolderOrder(in: parent)
        guard let i = order.firstIndex(of: folder), i > 0 else { return }
        order.swapAt(i, i - 1)
        setFolderOrder(order, in: parent)
    }

    func moveFolderDown(_ folder: URL) {
        let parent = folder.deletingLastPathComponent()
        var order = currentFolderOrder(in: parent)
        guard let i = order.firstIndex(of: folder), i < order.count - 1 else { return }
        order.swapAt(i, i + 1)
        setFolderOrder(order, in: parent)
    }

    // MARK: - Song order

    /// Moves `song` one place up in the currently displayed list.
    func moveSongUp(_ song: Song, scopeKey: URL) {
        let list = displayedSongs
        guard let i = list.firstIndex(where: { $0.url == song.url }), i > 0 else { return }
        var ordered = list.map { $0.url }
        ordered.swapAt(i, i - 1)
        songOrder[scopeKey] = ordered
        saveSongOrder()
    }

    /// Moves `song` one place down in the currently displayed list.
    func moveSongDown(_ song: Song, scopeKey: URL) {
        let list = displayedSongs
        guard let i = list.firstIndex(where: { $0.url == song.url }), i < list.count - 1 else { return }
        var ordered = list.map { $0.url }
        ordered.swapAt(i, i + 1)
        songOrder[scopeKey] = ordered
        saveSongOrder()
    }

    /// Saves `order` as the song order for this view in one go (used when a
    /// drag in Edit Order mode is dropped; the drag itself works on a local copy).
    func setSongOrder(_ order: [URL], scopeKey: URL) {
        guard songOrder[scopeKey] != order else { return }
        songOrder[scopeKey] = order
        saveSongOrder()
    }

    /// Whether the user has arranged songs in this view themselves.
    func hasCustomSongOrder(scopeKey: URL) -> Bool {
        !(songOrder[scopeKey] ?? []).isEmpty
    }

    /// Forgets the custom order for this view, going back to the default order.
    func resetSongOrder(scopeKey: URL) {
        songOrder.removeValue(forKey: scopeKey)
        saveSongOrder()
    }

    // MARK: - Internals

    /// The subfolders of `parent` exactly as the sidebar currently shows them.
    private func currentFolderOrder(in parent: URL) -> [URL] {
        orderedChildren(of: parent, candidates: subfolders(of: parent))
    }

    private func setFolderOrder(_ order: [URL], in parent: URL) {
        folderOrder[parent] = order
        saveFolderOrder()
    }
}
