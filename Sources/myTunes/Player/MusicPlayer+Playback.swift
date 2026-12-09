import Foundation
import AVFoundation

/// Transport controls: play, pause, next, previous, stop, seek.
extension MusicPlayer {

    /// Replaces the queue with `queue` and starts playing `song` from it.
    func play(_ song: Song, in queue: [Song]) {
        guard let idx = queue.firstIndex(where: { $0.url == song.url }) else { return }
        playbackQueue = queue
        playInQueue(at: idx)
    }

    /// Pauses/resumes the current song, or starts the visible list if nothing is loaded.
    func togglePlayPause() {
        if let p = audioPlayer {
            if p.isPlaying { p.pause(); isPlaying = false }
            else { p.play(); isPlaying = true }
        } else {
            playFirstDisplayedSong()
        }
    }

    /// Advances to the next queued song; stops at the end of the queue.
    func next() {
        guard let i = currentIndex else {
            playFirstDisplayedSong()
            return
        }
        if i + 1 < playbackQueue.count { playInQueue(at: i + 1) }
        else { stop() }
    }

    /// Restarts the current song if more than 3s in, otherwise goes to the previous one.
    func previous() {
        guard let i = currentIndex else { return }
        if (audioPlayer?.currentTime ?? 0) > 3 {
            restartCurrentSong()
        } else if i > 0 {
            playInQueue(at: i - 1)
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
    }

    func seek(to t: TimeInterval) {
        guard let p = audioPlayer else { return }
        let clamped = min(max(0, t), p.duration)
        p.currentTime = clamped
        currentTime = clamped
    }

    // MARK: - Internals

    /// Loads and plays the queue item at `index`.
    func playInQueue(at index: Int) {
        guard playbackQueue.indices.contains(index) else { return }
        let song = playbackQueue[index]
        do {
            progressTimer?.invalidate()
            audioPlayer?.stop()
            let p = try AVAudioPlayer(contentsOf: song.url)
            p.delegate = self
            p.volume = volume
            p.prepareToPlay()
            p.play()
            audioPlayer = p
            currentIndex = index
            currentTime = 0
            isPlaying = true
            startProgressTimer()
        } catch {
            print("Failed to play \(song.url.lastPathComponent): \(error)")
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
    }

    /// Mirrors the audio player's position into `currentTime` for the seek bar.
    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, let p = self.audioPlayer else { return }
                self.currentTime = p.currentTime
            }
        }
    }
}

// MARK: - AVAudioPlayerDelegate

extension MusicPlayer: AVAudioPlayerDelegate {
    /// Auto-advance when a song finishes.
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.next()
        }
    }
}
