import Foundation

/// The playback position, kept apart from `MusicPlayer`.
///
/// It changes several times a second while a song plays. If it were published by
/// `MusicPlayer`, every view observing the player (the sidebar tree, the whole song
/// list, …) would redraw on each tick. Only the seek bar observes this object, so a
/// tick redraws just the seek bar.
@MainActor
final class PlaybackProgress: ObservableObject {
    /// Seconds into the current song.
    @Published private(set) var currentTime: TimeInterval = 0

    nonisolated init() {}

    /// Updates the position, publishing only when it actually changed (the timer
    /// keeps ticking while paused, and those ticks must not redraw anything).
    func update(_ time: TimeInterval) {
        if time != currentTime { currentTime = time }
    }
}
