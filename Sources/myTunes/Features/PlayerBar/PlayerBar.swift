import SwiftUI

/// The bottom bar: now-playing info on the left, transport controls and seek bar
/// in the middle, volume on the right.
struct PlayerBar: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    var body: some View {
        HStack(spacing: 16) {
            nowPlaying
                .frame(width: 260, alignment: .leading)

            VStack(spacing: 6) {
                transportControls
                seekBar
            }
            .frame(maxWidth: .infinity)

            volumeControl
                .frame(width: 160, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .frame(maxHeight: .infinity)
        .themedSurface(.bar, scheme: scheme)
    }

    // MARK: - Pieces

    private var nowPlaying: some View {
        HStack(spacing: 12) {
            ArtworkView(url: player.currentSong?.url, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.currentSong?.title ?? "—")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text(scheme))
                    .lineLimit(1)
                Text(player.currentSong?.artist ?? "")
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
            }
        }
    }

    private var transportControls: some View {
        HStack(spacing: 14) {
            modeButton(symbol: "shuffle", isOn: player.isShuffled,
                       help: player.isShuffled ? "Shuffle: On" : "Shuffle: Off") {
                player.toggleShuffle()
            }

            ChromeButton(size: 42, radius: Theme.R.md, scheme: scheme) {
                player.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 20, weight: .semibold))
            }

            PlayPauseButton(player: player, scheme: scheme)

            ChromeButton(size: 42, radius: Theme.R.md, scheme: scheme) {
                player.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 20, weight: .semibold))
            }

            modeButton(symbol: player.repeatMode.symbolName, isOn: player.repeatMode != .off,
                       help: player.repeatMode.helpText) {
                player.cycleRepeatMode()
            }
        }
    }

    /// A small shuffle / repeat toggle: accent-coloured with a dot underneath when on.
    private func modeButton(symbol: String, isOn: Bool, help: String,
                            action: @escaping () -> Void) -> some View {
        ChromeButton(size: 34, radius: Theme.R.md, scheme: scheme, action: action) {
            VStack(spacing: 2) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                Circle()
                    .frame(width: 4, height: 4)
                    .opacity(isOn ? 1 : 0)
            }
            .foregroundColor(isOn ? Theme.accent(scheme) : Theme.secondaryText(scheme))
            .offset(y: 3)
        }
        .help(help)
        .accessibilityLabel(help)
    }

    private var seekBar: some View {
        SeekBar(
            progress: player.progress,
            duration: player.currentSong?.duration,
            scheme: scheme,
            onSeek: { player.seek(to: $0) }
        )
    }

    private var volumeControl: some View {
        HStack(spacing: 8) {
            Image(systemName: player.volume < 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 16, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundColor(Theme.text(scheme))
                .frame(width: 22)
            Slider(value: Binding(
                get: { Double(player.volume) },
                set: { player.volume = Float($0) }
            ), in: 0...1)
            .tint(Theme.text(scheme))
            .frame(width: 100)
        }
    }
}

/// The position slider and times. The only view that observes `PlaybackProgress`,
/// so playback ticks redraw just this, not the rest of the app.
private struct SeekBar: View {
    @ObservedObject var progress: PlaybackProgress
    /// Length of the current song; `nil` with nothing loaded.
    let duration: TimeInterval?
    let scheme: ColorScheme
    let onSeek: (TimeInterval) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(progress.currentTime.formattedDuration)
                .font(.caption2.monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
                .frame(width: 40, alignment: .trailing)
            Slider(
                value: Binding(
                    get: { progress.currentTime },
                    set: { onSeek($0) }
                ),
                in: 0...max(0.01, duration ?? 0.01)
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
