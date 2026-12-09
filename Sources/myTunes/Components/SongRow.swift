import SwiftUI

/// A row in the large song lists (Library, Search results, Queue): track number
/// (or play/pause on hover, waveform when current), artwork, title/artist, duration.
struct SongRow: View {
    let index: Int
    let song: Song
    let isCurrent: Bool
    let isPlaying: Bool
    let scheme: ColorScheme
    let player: MusicPlayer
    let onTap: () -> Void
    @State private var hover = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                if hover {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Theme.text(scheme))
                } else if isCurrent {
                    Image(systemName: "waveform")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Theme.accent(scheme))
                } else {
                    Text("\(index + 1)")
                        .foregroundColor(Theme.secondaryText(scheme))
                        .font(.callout.monospacedDigit())
                }
            }
            .frame(width: 32, alignment: .leading)

            ArtworkView(url: song.url, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(song.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(isCurrent ? Theme.accent(scheme) : Theme.text(scheme))
                    .lineLimit(1)
                Text(song.artist)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
            }
            Spacer()
            Text(song.duration.formattedDuration)
                .font(.system(size: 13).monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
                .frame(width: 90, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .squircle(hover ? Theme.hover(scheme) : Color.clear, radius: Theme.R.lg)
        .contentShape(Squircle(radius: Theme.R.lg))
        .onHover { hover = $0 }
        .onTapGesture(perform: onTap)
    }
}

/// The "#  TITLE  DURATION" column header (plus divider) above a song list.
struct SongListHeader: View {
    let scheme: ColorScheme

    var body: some View {
        HStack {
            Text("#").frame(width: 32, alignment: .leading)
            Text("TITLE")
            Spacer()
            Text("DURATION").frame(width: 90, alignment: .trailing)
        }
        .font(.caption.bold())
        .foregroundColor(Theme.secondaryText(scheme))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)

        Divider().background(Theme.secondaryText(scheme).opacity(0.2))
    }
}
