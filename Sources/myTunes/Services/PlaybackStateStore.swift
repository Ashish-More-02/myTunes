import Foundation

/// Saves what was playing (queue, current song, position) so the next launch can
/// pick up where the user left off.
///
/// Kept in its own small file, `playback.json`, next to `library.json`, rather than
/// in `LibraryStore.Snapshot`: the position is saved every few seconds while
/// playing, and rewriting the whole library cache that often would be wasteful.
///
/// Encoding and writing happen on a background queue, so a large queue never
/// costs the main thread anything. Saves that arrive in quick succession (e.g.
/// several queue edits in a row) are coalesced into one write; `flush()` forces
/// the pending one out synchronously (used at quit).
final class PlaybackStateStore: @unchecked Sendable {
    static let shared = PlaybackStateStore()

    /// A stable on-disk contract: only add optional fields.
    struct State: Codable, Equatable {
        /// The queue in play order (shuffled order when shuffle is on).
        var queue: [URL]
        /// The queue's order before shuffling; empty when shuffle is off.
        var unshuffledQueue: [URL]
        /// The song that was loaded, if any.
        var currentURL: URL?
        /// Seconds into `currentURL`.
        var position: TimeInterval
    }

    private let fileURL = FileManager.default.myTunesSupportDirectory
        .appendingPathComponent("playback.json")

    /// Serialises all disk access; everything below is only touched on it.
    private let ioQueue = DispatchQueue(label: "myTunes.PlaybackStateStore", qos: .utility)
    /// How long to wait for more saves before writing.
    private let coalesceDelay: TimeInterval = 0.5

    /// The last thing written, so unchanged state isn't written again.
    private var lastSaved: State?
    /// The newest state not yet written.
    private var pending: State?
    /// `true` while a delayed write is scheduled.
    private var writeScheduled = false

    /// Reads the saved state synchronously (called once at launch).
    func load() -> State? {
        ioQueue.sync {
            guard let data = try? Data(contentsOf: fileURL),
                  let state = try? JSONDecoder().decode(State.self, from: data) else { return nil }
            lastSaved = state
            return state
        }
    }

    /// Queues `state` to be written shortly. Cheap to call often.
    func save(_ state: State) {
        ioQueue.async { [self] in
            pending = state
            guard !writeScheduled else { return }
            writeScheduled = true
            ioQueue.asyncAfter(deadline: .now() + coalesceDelay) { [self] in
                writeScheduled = false
                writePending()
            }
        }
    }

    /// Writes any pending state right now, blocking until it's on disk.
    func flush() {
        ioQueue.sync { writePending() }
    }

    func clear() {
        ioQueue.async { [self] in
            pending = nil
            lastSaved = nil
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    // MARK: - Internals

    /// Must run on `ioQueue`.
    private func writePending() {
        guard let state = pending else { return }
        pending = nil
        guard state != lastSaved else { return }
        guard let data = try? JSONEncoder().encode(state) else { return }
        do {
            try data.write(to: fileURL, options: [.atomic])
            lastSaved = state
        } catch {
            print("Saving playback state failed: \(error)")
        }
    }
}
