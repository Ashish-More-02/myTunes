import AppKit

/// "Resume where you left off": saves the queue, current song and position to
/// `PlaybackStateStore`, and loads them back (paused) at the next launch.
///
/// Optional: Settings → Playback → Resume where you left off (`resumePlaybackEnabled`).
/// The state is saved on song change, pause, stop, queue edits, quit and every ~10 s
/// while playing. Writes happen off the main thread (see `PlaybackStateStore`).
extension MusicPlayer {

    /// Writes the current queue and position, if resuming is enabled.
    func savePlaybackState() {
        ticksSinceStateSave = 0
        guard resumePlaybackEnabled else { return }
        guard !playbackQueue.isEmpty else {
            PlaybackStateStore.shared.clear()
            return
        }
        PlaybackStateStore.shared.save(.init(
            queue: playbackQueue.map(\.url),
            unshuffledQueue: unshuffledQueue.map(\.url),
            currentURL: currentSong?.url,
            position: audioPlayer?.currentTime ?? 0
        ))
    }

    /// Rebuilds the saved queue from the cached library and loads the saved song,
    /// paused, at its saved position. Songs no longer in the library are skipped.
    /// Called once from `init`, after the cached library is restored.
    func restorePlaybackState() {
        guard resumePlaybackEnabled, let state = PlaybackStateStore.shared.load() else { return }
        let byURL = Dictionary(songs.map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
        let queue = state.queue.compactMap { byURL[$0] }
        guard !queue.isEmpty else { return }

        playbackQueue = queue
        unshuffledQueue = isShuffled ? state.unshuffledQueue.compactMap { byURL[$0] } : []
        if let url = state.currentURL, let index = queue.firstIndex(where: { $0.url == url }) {
            loadQueueItem(at: index, startAt: state.position, autoplay: false)
        }
    }

    /// Reacts to the Settings toggle: saves now when turned on, deletes the saved
    /// state when turned off.
    func resumePlaybackSettingChanged() {
        UserDefaults.standard.set(resumePlaybackEnabled, forKey: PreferenceKeys.resumePlaybackEnabled)
        if resumePlaybackEnabled { savePlaybackState() } else { PlaybackStateStore.shared.clear() }
    }

    /// Saves the playback state one last time when the app quits.
    func observeAppTermination() {
        NotificationCenter.default.addObserver(
            self, selector: #selector(appWillTerminate),
            name: NSApplication.willTerminateNotification, object: nil)
    }

    @objc private func appWillTerminate(_ note: Notification) {
        savePlaybackState()
        // Writes are asynchronous and coalesced; make sure the last one lands.
        PlaybackStateStore.shared.flush()
    }
}
