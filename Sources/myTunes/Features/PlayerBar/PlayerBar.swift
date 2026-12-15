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
                TransportControls(player: player, scheme: scheme)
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
