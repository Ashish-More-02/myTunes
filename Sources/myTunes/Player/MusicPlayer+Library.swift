import AppKit

/// Choosing, scanning, rescanning and forgetting the music folder, plus
/// watching it for changes on disk.
extension MusicPlayer {

    /// Shows an open panel and loads the chosen folder as the library.
    func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose Music Folder"
        if panel.runModal() == .OK, let url = panel.url {
            Task { await loadFolder(url) }
        }
    }

    /// Replaces the whole library with a fresh scan of `url`.
    func loadFolder(_ url: URL) async {
        folderURL = url
        isLoading = true
        stop()
        songs = []
        folders = []
        selectedFolderURL = nil
        stopWatching()

        let found = LibraryScanner.scan(url)
        var loaded: [Song] = []
        for u in found.songs {
            let s = await Song.load(from: u)
            loaded.append(s)
        }
        songs = loaded
        folders = found.folders
        isLoading = false
        saveSnapshot()

        if autoWatchEnabled { startWatching() }
    }

    /// Re-scans the current folder, reusing metadata for songs we already know and
    /// only reading tags for new files. Keeps the current song highlighted and
    /// clears the folder selection if that folder disappeared.
    func rescan() async {
        guard let folder = folderURL else { return }
        let found = LibraryScanner.scan(folder)

        let existingByURL: [URL: Song] = Dictionary(uniqueKeysWithValues: songs.map { ($0.url, $0) })
        var merged: [Song] = []
        var changed = false

        for url in found.songs {
            if let existing = existingByURL[url] {
                merged.append(existing)
            } else {
                let s = await Song.load(from: url)
                merged.append(s)
                changed = true
            }
        }
        if merged.count != songs.count { changed = true }
        if found.folders != folders { changed = true }

        let currentURL = currentSong?.url
        songs = merged
        folders = found.folders

        if let url = currentURL,
           let qi = playbackQueue.firstIndex(where: { $0.url == url }) {
            currentIndex = qi
        }
        if changed { saveSnapshot() }

        if let sel = selectedFolderURL, sel.path != folder.path, !found.folders.contains(where: { $0.path == sel.path }) {
            selectedFolderURL = nil
        }
    }

    /// Stops playback, clears everything in memory and deletes the library cache.
    /// Files on disk are not touched.
    func forgetLibrary() {
        stop()
        stopWatching()
        songs = []
        folders = []
        selectedFolderURL = nil
        playbackQueue = []
        unshuffledQueue = []
        currentIndex = nil
        folderURL = nil
        refreshNowPlaying()
        LibraryStore.shared.clear()
        PlaybackStateStore.shared.clear()
    }

    // MARK: - Startup

    /// Shows the cached library immediately, then refreshes it from disk in the background.
    func restoreCachedLibrary() {
        guard let snapshot = LibraryStore.shared.load() else { return }
        folderURL = snapshot.folderURL
        songs = snapshot.songs
        deriveFoldersFromSongs()
        if folderURL != nil {
            Task { @MainActor in
                await rescan()
                if autoWatchEnabled { startWatching() }
            }
        }
    }

    private func deriveFoldersFromSongs() {
        guard let root = folderURL else { folders = []; return }
        folders = LibraryScanner.folders(containing: songs, under: root)
    }

    // MARK: - Folder watching

    func startWatching() {
        stopWatching()
        guard let folder = folderURL else { return }
        let w = FolderWatcher(url: folder) { [weak self] in
            guard let self = self else { return }
            Task { @MainActor in await self.rescan() }
        }
        w.start()
        folderWatcher = w
    }

    func stopWatching() {
        folderWatcher?.stop()
        folderWatcher = nil
    }
}
