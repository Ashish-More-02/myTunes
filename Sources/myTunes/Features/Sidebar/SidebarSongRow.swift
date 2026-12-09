import SwiftUI

/// A compact song row inside the sidebar folder tree.
struct SidebarSongRow: View {
    let song: Song
    let depth: Int
    let isCurrent: Bool
    let isPlaying: Bool
    let scheme: ColorScheme
    let player: MusicPlayer
    let onTap: () -> Void
    @State private var hover = false

    var body: some View {
        HStack(spacing: 8) {
            Color.clear.frame(width: CGFloat(depth) * FolderTreeNodeView.indentPerLevel, height: 1)
            Color.clear.frame(width: 18, height: 18) // aligns with the folder chevron

            ArtworkView(url: song.url, size: 24)

            Text(song.title)
                .font(.system(size: 12, weight: isCurrent ? .semibold : .regular))
                .foregroundColor(isCurrent ? Theme.accent(scheme) : Theme.text(scheme))
                .lineLimit(1)

            Spacer(minLength: 4)

            if isCurrent {
                Image(systemName: isPlaying ? "speaker.wave.2.fill" : "pause.fill")
                    .font(.system(size: 10))
                    .foregroundColor(Theme.accent(scheme))
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .squircle(hover ? Theme.hover(scheme).opacity(0.6) : Color.clear, radius: Theme.R.md)
        .contentShape(Squircle(radius: Theme.R.md))
        .onHover { hover = $0 }
        .onTapGesture(perform: onTap)
    }
}
