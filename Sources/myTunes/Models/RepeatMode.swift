import Foundation

/// What happens when the current song or the end of the queue is reached.
///
/// The raw values are persisted under `PreferenceKeys.repeatMode`: don't rename them.
enum RepeatMode: String, CaseIterable {
    /// Play the queue once, then stop.
    case off
    /// Go back to the start of the queue after the last song.
    case all
    /// Replay the current song when it finishes. Next / Previous still move through the queue.
    case one

    /// The mode the repeat button switches to next: off → all → one → off.
    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }

    /// SF Symbol for the player bar button.
    var symbolName: String {
        self == .one ? "repeat.1" : "repeat"
    }

    /// Tooltip text for the player bar button.
    var helpText: String {
        switch self {
        case .off: return "Repeat: Off"
        case .all: return "Repeat: All"
        case .one: return "Repeat: One"
        }
    }
}
