import AppKit
import MediaPlayer

/// The system's Now Playing integration: media keys (F7–F9), AirPods and headphone
/// controls, and the Now Playing widget in Control Center and the menu bar.
///
/// macOS sends those controls to whichever app most recently published Now Playing
/// info, so `refreshNowPlaying()` must run on every play / pause / seek / song change.
/// It's cheap: the system extrapolates the position from the playback rate, so
/// there's no need to call it on every progress tick.
extension MusicPlayer {

    /// Hooks the remote commands up to the player. Called once from `init`.
    func setUpRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            self?.onMain { $0.resume() } ?? .commandFailed
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.onMain { $0.pause() } ?? .commandFailed
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.onMain { $0.togglePlayPause() } ?? .commandFailed
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.onMain { $0.next() } ?? .commandFailed
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.onMain { $0.previous() } ?? .commandFailed
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let time = event.positionTime
            return self?.onMain { $0.seek(to: time) } ?? .commandFailed
        }
    }

    /// Publishes the current song, position and play state to the system.
    func refreshNowPlaying() {
        let center = MPNowPlayingInfoCenter.default()
        guard let song = currentSong else {
            center.nowPlayingInfo = nil
            center.playbackState = .stopped
            nowPlayingArtworkURL = nil
            return
        }

        let isNewSong = nowPlayingArtworkURL != song.url
        // Same song: keep the dictionary so its artwork survives.
        var info = isNewSong ? [:] : (center.nowPlayingInfo ?? [:])
        info[MPMediaItemPropertyTitle] = song.title
        info[MPMediaItemPropertyArtist] = song.artist
        info[MPMediaItemPropertyAlbumTitle] = song.album
        info[MPMediaItemPropertyPlaybackDuration] = audioPlayer?.duration ?? song.duration
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = audioPlayer?.currentTime ?? 0
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        info[MPNowPlayingInfoPropertyMediaType] = MPNowPlayingInfoMediaType.audio.rawValue
        center.nowPlayingInfo = info
        center.playbackState = isPlaying ? .playing : (audioPlayer == nil ? .stopped : .paused)

        if isNewSong {
            nowPlayingArtworkURL = song.url
            loadNowPlayingArtwork(for: song.url)
        }
    }

    // MARK: - Internals

    /// Adds the song's cover to the Now Playing info once `ArtworkCache` has it.
    private func loadNowPlayingArtwork(for url: URL) {
        Task { [weak self] in
            guard let image = await ArtworkCache.shared.image(for: url) else { return }
            // Skip if the song changed while the cover was loading.
            guard let self, self.nowPlayingArtworkURL == url else { return }
            let center = MPNowPlayingInfoCenter.default()
            var info = center.nowPlayingInfo ?? [:]
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            center.nowPlayingInfo = info
        }
    }

    /// Runs a command on the main actor. Remote command handlers must answer
    /// synchronously, so this reports success straight away.
    private nonisolated func onMain(_ action: @escaping @MainActor (MusicPlayer) -> Void) -> MPRemoteCommandHandlerStatus {
        Task { @MainActor in action(self) }
        return .success
    }
}
