import Foundation

/// Editing the playback queue. Every mutation keeps `currentIndex` pointing at
/// the same song it pointed at before.
extension MusicPlayer {

    /// Inserts `song` right after the current song (or at the end if nothing is playing).
    /// Does nothing if it's already queued.
    func addToQueue(_ song: Song) {
        guard !playbackQueue.contains(where: { $0.url == song.url }) else { return }
        if isShuffled {
            // Also place it after the current song in the pre-shuffle order, so
            // turning shuffle off keeps it where the user expects. Drop any stale
            // copy first (left behind by `removeFromQueue`) so it can't appear twice.
            unshuffledQueue.removeAll { $0.url == song.url }
            if let current = currentSong, let ui = unshuffledQueue.firstIndex(of: current) {
                unshuffledQueue.insert(song, at: ui + 1)
            } else {
                unshuffledQueue.append(song)
            }
        }
        if let ci = currentIndex, playbackQueue.indices.contains(ci) {
            playbackQueue.insert(song, at: ci + 1)
        } else {
            playbackQueue.append(song)
        }
        savePlaybackState()
    }

    func playQueueItem(at index: Int) {
        guard playbackQueue.indices.contains(index) else { return }
        playInQueue(at: index)
    }

    /// Removes a queue item; removing the current song stops playback.
    func removeFromQueue(at index: Int) {
        guard playbackQueue.indices.contains(index) else { return }
        let wasCurrent = currentIndex == index
        // Stop while `currentIndex` still points at the song being removed, so
        // Now Playing and the saved state never see the song after it.
        if wasCurrent { stop() }
        let removed = playbackQueue.remove(at: index)
        unshuffledQueue.removeAll { $0.url == removed.url }
        if wasCurrent {
            currentIndex = nil
            refreshNowPlaying()
        } else if let ci = currentIndex, index < ci {
            currentIndex = ci - 1
        }
        savePlaybackState()
    }

    func moveQueueItemUp(at index: Int) {
        guard playbackQueue.indices.contains(index), index > 0 else { return }
        swapQueueItems(index, index - 1)
    }

    func moveQueueItemDown(at index: Int) {
        guard playbackQueue.indices.contains(index), index < playbackQueue.count - 1 else { return }
        swapQueueItems(index, index + 1)
    }

    func clearQueue() {
        stop()
        playbackQueue = []
        unshuffledQueue = []
        currentIndex = nil
        refreshNowPlaying()
        savePlaybackState()
    }

    // MARK: - Internals

    /// Swaps two queue entries and keeps `currentIndex` following the current song.
    private func swapQueueItems(_ a: Int, _ b: Int) {
        playbackQueue.swapAt(a, b)
        if currentIndex == a { currentIndex = b }
        else if currentIndex == b { currentIndex = a }
        savePlaybackState()
    }
}
