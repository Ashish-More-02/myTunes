import SwiftUI

/// The position slider and times, used by the player bar and the menu-bar player.
/// The only kind of view that observes `PlaybackProgress`, so playback ticks
/// redraw just the seek bar, not the rest of the app.
///
/// While the thumb is being dragged, the position is only shown locally; the
/// player seeks once, on release. Seeking on every drag step would also republish
/// Now Playing info to the system dozens of times a second. Clicks on the track
/// and keyboard / accessibility adjustments still seek immediately.
struct SeekBar: View {
    @ObservedObject var progress: PlaybackProgress
    /// Length of the current song; `nil` with nothing loaded.
    let duration: TimeInterval?
    let scheme: ColorScheme
    let onSeek: (TimeInterval) -> Void

    @State private var isDragging = false
    /// Where the thumb is while dragging; `nil` otherwise.
    @State private var dragTime: TimeInterval?

    private var shownTime: TimeInterval { dragTime ?? progress.currentTime }

    var body: some View {
        HStack(spacing: 8) {
            Text(shownTime.formattedDuration)
                .font(.caption2.monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
                .frame(width: 40, alignment: .trailing)
            Slider(
                value: Binding(
                    get: { shownTime },
                    set: { t in
                        if isDragging { dragTime = t } else { onSeek(t) }
                    }
                ),
                in: 0...max(0.01, duration ?? 0.01),
                onEditingChanged: { editing in
                    isDragging = editing
                    if !editing, let t = dragTime {
                        onSeek(t)
                        dragTime = nil
                    }
                }
            )
            .tint(Theme.accent(scheme))
            .disabled(duration == nil)
            Text((duration ?? 0).formattedDuration)
                .font(.caption2.monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
                .frame(width: 40, alignment: .leading)
        }
    }
}
