import Foundation

/// Operations that change files on disk: creating folders, moving songs between
/// folders, and moving songs/folders to the Trash. Each one updates in-memory
/// state, the playback queue and saved orderings to match, then persists.
extension MusicPlayer {

    // MARK: - Create

    /// Creates `parent/name` on disk and appends it to the end of `parent`'s custom order.
    /// Slashes in `name` become dashes. Returns the new folder, or `nil` on failure.
    @discardableResult
    func createSubfolder(in parent: URL, named name: String) -> URL? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let safe = trimmed.replacingOccurrences(of: "/", with: "-")
        let dest = parent.appendingPathComponent(safe, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dest, withIntermediateDirectories: false)
            if !folders.contains(dest) {
                folders.append(dest)
                folders = LibraryScanner.sortedByPath(folders)
            }
            var order = folderOrder[parent] ?? []
            order.append(dest)
            folderOrder[parent] = order
            saveFolderOrder()
            return dest
        } catch {
            print("Create folder failed: \(error)")
            return nil
        }
    }

    // MARK: - Delete (to Trash)

    func deleteSong(_ song: Song) {
        do {
            try FileManager.default.trashItem(at: song.url, resultingItemURL: nil)
        } catch {
            print("Delete song failed: \(error)")
            return
        }
        let wasCurrent = currentSong?.url == song.url
        if wasCurrent { stop() }
        if let qi = playbackQueue.firstIndex(where: { $0.url == song.url }) {
            playbackQueue.remove(at: qi)
            if wasCurrent {
                currentIndex = nil
            } else if let ci = currentIndex, qi < ci {
                currentIndex = ci - 1
            }
        }
        unshuffledQueue.removeAll { $0.url == song.url }
        if wasCurrent { refreshNowPlaying() }
        savePlaybackState()
        songs.removeAll { $0.url == song.url }
        for (k, v) in songOrder {
            let filtered = v.filter { $0 != song.url }
            if filtered.count != v.count { songOrder[k] = filtered }
        }
        saveSongOrder()
        saveSnapshot()
    }

    /// Trashes `folder` and everything inside it. The library root can't be deleted.
    func deleteFolder(_ folder: URL) {
        guard let root = folderURL else { return }
        guard folder.path != root.path else { return }
        do {
            try FileManager.default.trashItem(at: folder, resultingItemURL: nil)
        } catch {
            print("Delete folder failed: \(error)")
            return
        }
        let gone: (URL) -> Bool = { $0.isSameOrInside(folder) }

        let current = currentSong
        if let cs = current, gone(cs.url) { stop() }
        playbackQueue.removeAll { gone($0.url) }
        unshuffledQueue.removeAll { gone($0.url) }
        // Re-point at the current song: removing earlier queue items shifts it.
        currentIndex = current.flatMap { cs in playbackQueue.firstIndex { $0.url == cs.url } }
        refreshNowPlaying()
        savePlaybackState()
        songs.removeAll { gone($0.url) }
        folders.removeAll { gone($0) }

        if let sel = selectedFolderURL, gone(sel) {
            selectedFolderURL = nil
        }

        let parent = folder.deletingLastPathComponent()
        if var order = folderOrder[parent] {
            order.removeAll { $0 == folder }
            folderOrder[parent] = order
        }
        for key in folderOrder.keys where gone(key) {
            folderOrder.removeValue(forKey: key)
        }
        saveFolderOrder()

        for key in songOrder.keys where gone(key) {
            songOrder.removeValue(forKey: key)
        }
        for (k, v) in songOrder {
            let filtered = v.filter { !gone($0) }
            if filtered.count != v.count { songOrder[k] = filtered }
        }
        saveSongOrder()

        saveSnapshot()
    }

    // MARK: - Move

    /// Moves an audio file into `targetFolder` (which must be inside the library).
    ///
    /// Works for songs already in the library (drag between sidebar folders) and
    /// for files dropped from Finder. Name clashes get a " (n)" suffix. Falls back
    /// to copy + delete when a plain move isn't possible (e.g. across volumes).
    func moveSong(fromURL sourceURL: URL, toFolder targetFolder: URL) async {
        let fm = FileManager.default
        guard let root = folderURL else { return }

        guard fm.isExistingDirectory(targetFolder) else { return }
        guard targetFolder.isSameOrInside(root) else { return }
        guard AudioFormat.isSupported(sourceURL) else { return }
        guard fm.isExistingFile(sourceURL) else { return }
        if sourceURL.deletingLastPathComponent().path == targetFolder.path { return }

        let dest = fm.uniqueDestination(in: targetFolder, filename: sourceURL.lastPathComponent)

        do {
            try fm.moveItem(at: sourceURL, to: dest)
        } catch {
            do {
                try fm.copyItem(at: sourceURL, to: dest)
                try? fm.removeItem(at: sourceURL)
            } catch {
                print("Move failed: \(error)")
                return
            }
        }

        if let i = songs.firstIndex(where: { $0.url == sourceURL }) {
            songs[i] = songs[i].relocated(to: dest)
        } else if !songs.contains(where: { $0.url == dest }) {
            let s = await Song.load(from: dest)
            if !songs.contains(where: { $0.url == dest }) {
                songs.append(s)
            }
        }

        if let i = playbackQueue.firstIndex(where: { $0.url == sourceURL }) {
            playbackQueue[i] = playbackQueue[i].relocated(to: dest)
        }
        if let i = unshuffledQueue.firstIndex(where: { $0.url == sourceURL }) {
            unshuffledQueue[i] = unshuffledQueue[i].relocated(to: dest)
        }
        savePlaybackState()

        if !folders.contains(targetFolder), targetFolder.path != root.path {
            folders.append(targetFolder)
            folders = LibraryScanner.sortedByPath(folders)
        }

        saveSnapshot()
    }
}
