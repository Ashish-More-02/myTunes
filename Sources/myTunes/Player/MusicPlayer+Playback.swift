import Foundation
import AVFoundation

/// Transport controls: play, pause, next, previous, stop, seek.
extension MusicPlayer {

    /// Replaces the queue with `queue` and starts playing `song` from it.
    /// With shuffle on, `song` plays first and the rest of `queue` follows shuffled.
    func play(_ song: Song, in queue: [Song]) {
        guard let idx = queue.firstIndex(where: { $0.url == song.url }) else { return }
        if isShuffled {
            unshuffledQueue = queue
            playbackQueue = Self.shuffled(queue, first: song)
            playInQueue(at: 0)
        } else {
            unshuffledQueue = []
            playbackQueue = queue
            playInQueue(at: idx)
        }
    }

    /// Pauses/resumes the current song, or starts the visible list if nothing is loaded.
    func togglePlayPause() {
        if audioPlayer?.isPlaying == true { pause() } else { resume() }
    }

    /// Resumes the loaded song, or starts the visible list if nothing is loaded.
    func resume() {
        guard let p = audioPlayer else {
            playFirstDisplayedSong()
            return
        }
        guard !p.isPlaying else { return }
        p.play()
        isPlaying = true
        refreshNowPlaying()
    }

    func pause() {
        guard let p = audioPlayer, p.isPlaying else { return }
        p.pause()
        isPlaying = false
        refreshNowPlaying()
        savePlaybackState()
    }

    /// Advances to the next queued song. At the end of the queue it wraps around
    /// with Repeat All, otherwise stops.
    func next() {
        guard let i = currentIndex else {
            playFirstDisplayedSong()
            return
        }
        if i + 1 < playbackQueue.count {
            playInQueue(at: i + 1)
        } else if repeatMode == .all, !playbackQueue.isEmpty {
            playInQueue(at: 0)
        } else {
            stop()
        }
    }

    /// Restarts the current song if more than 3s in, otherwise goes to the previous one
    /// (wrapping to the last song with Repeat All).
    func previous() {
        guard let i = currentIndex else { return }
        if (audioPlayer?.currentTime ?? 0) > 3 {
            restartCurrentSong()
        } else if i > 0 {
            playInQueue(at: i - 1)
        } else if repeatMode == .all, playbackQueue.count > 1 {
            playInQueue(at: playbackQueue.count - 1)
        } else {
            restartCurrentSong()
        }
    }

    /// Unloads the audio player. The queue and `currentIndex` are left untouched.
    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentTime = 0
        progressTimer?.invalidate()
        progressTimer = nil
        refreshNowPlaying()
        savePlaybackState()
    }

    func seek(to t: TimeInterval) {
        guard let p = audioPlayer else { return }
        let clamped = min(max(0, t), p.duration)
        p.currentTime = clamped
        currentTime = clamped
        refreshNowPlaying()
    }

    // MARK: - Internals

    /// Loads and plays the queue item at `index`.
    func playInQueue(at index: Int) {
        loadQueueItem(at: index, startAt: 0, autoplay: true)
    }

    /// Loads the queue item at `index` at `time` seconds in, playing it only if
    /// `autoplay` is set. Returns `false` if the file couldn't be opened.
    @discardableResult
    func loadQueueItem(at index: Int, startAt time: TimeInterval, autoplay: Bool) -> Bool {
        guard playbackQueue.indices.contains(index) else { return false }
        let song = playbackQueue[index]
        do {
            progressTimer?.invalidate()
            audioPlayer?.stop()
            let p = try AVAudioPlayer(contentsOf: song.url)
            p.delegate = self
            p.volume = volume
            p.prepareToPlay()
            let start = min(max(0, time), p.duration)
            p.currentTime = start
            if autoplay { p.play() }
            audioPlayer = p
            currentIndex = index
            currentTime = start
            isPlaying = autoplay
            startProgressTimer()
            refreshNowPlaying()
            savePlaybackState()
            return true
        } catch {
            print("Failed to play \(song.url.lastPathComponent): \(error)")
            return false
        }
    }

    /// Called when a song plays to its end: replays it with Repeat One, otherwise advances.
    private func songDidFinish() {
        if repeatMode == .one, let i = currentIndex {
            playInQueue(at: i)
        } else {
            next()
        }
    }

    private func playFirstDisplayedSong() {
        let queue = displayedSongs
        if let first = queue.first {
            play(first, in: queue)
        }
    }

    private func restartCurrentSong() {
        audioPlayer?.currentTime = 0
        currentTime = 0
        refreshNowPlaying()
    }

    /// Mirrors the audio player's position into `currentTime` for the seek bar, and
    /// saves the playback state every ~10 s while playing.
    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, let p = self.audioPlayer else { return }
                self.currentTime = p.currentTime
                guard p.isPlaying else { return }
                self.ticksSinceStateSave += 1
                if self.ticksSinceStateSave >= 33 {
                    self.savePlaybackState()
                }
            }
        }
    }
}

// MARK: - AVAudioPlayerDelegate

extension MusicPlayer: AVAudioPlayerDelegate {
    /// Auto-advance (or repeat) when a song finishes.
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.songDidFinish()
        }
    }
}
