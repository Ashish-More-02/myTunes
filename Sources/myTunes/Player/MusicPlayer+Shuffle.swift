import Foundation

/// Shuffle and repeat.
///
/// Shuffle reorders `playbackQueue` itself, so the Queue screen always shows the
/// real play order. The order from before shuffling is kept in `unshuffledQueue`
/// and put back when shuffle is turned off.
extension MusicPlayer {

    // MARK: - Shuffle

    func toggleShuffle() {
        setShuffle(!isShuffled)
    }

    /// Turns shuffle on or off. The current song keeps playing: turning shuffle on
    /// moves it to the top of a shuffled queue, turning it off puts the queue back
    /// in its original order.
    func setShuffle(_ on: Bool) {
        guard on != isShuffled else { return }
        isShuffled = on
        UserDefaults.standard.set(on, forKey: PreferenceKeys.shuffleEnabled)

        guard !playbackQueue.isEmpty else {
            unshuffledQueue = []
            return
        }
        let current = currentSong
        if on {
            unshuffledQueue = playbackQueue
            playbackQueue = Self.shuffled(playbackQueue, first: current)
        } else {
            playbackQueue = unshuffledOrder()
            unshuffledQueue = []
        }
        if let current { currentIndex = playbackQueue.firstIndex(of: current) }
        savePlaybackState()
    }

    /// `songs` in random order, with `first` (if given) moved to the front.
    static func shuffled(_ songs: [Song], first: Song?) -> [Song] {
        let rest = songs.filter { $0 != first }.shuffled()
        guard let first, songs.contains(first) else { return rest }
        return [first] + rest
    }

    /// The current queue in its pre-shuffle order. Songs removed since shuffling
    /// are left out; songs added since shuffling go at the end.
    private func unshuffledOrder() -> [Song] {
        let inQueue = Set(playbackQueue)
        var result = unshuffledQueue.filter { inQueue.contains($0) }
        let known = Set(result)
        result += playbackQueue.filter { !known.contains($0) }
        return result
    }

    // MARK: - Repeat

    /// Steps through off → all → one → off.
    func cycleRepeatMode() {
        repeatMode = repeatMode.next
        UserDefaults.standard.set(repeatMode.rawValue, forKey: PreferenceKeys.repeatMode)
    }

    // MARK: - Persistence

    /// Reads the saved shuffle and repeat settings. Called once from `init`.
    func loadPlaybackModes() {
        let defaults = UserDefaults.standard
        isShuffled = defaults.bool(forKey: PreferenceKeys.shuffleEnabled)
        repeatMode = defaults.string(forKey: PreferenceKeys.repeatMode)
            .flatMap(RepeatMode.init(rawValue:)) ?? .off
        if defaults.object(forKey: PreferenceKeys.resumePlaybackEnabled) != nil {
            resumePlaybackEnabled = defaults.bool(forKey: PreferenceKeys.resumePlaybackEnabled)
        }
    }
}
