import SwiftUI

/// The large artwork + title block at the top of the Library screen.
///
/// Shows, in priority order: the song now playing, the selected folder,
/// "All Songs", or a welcome prompt when no library is chosen yet.
struct LibraryHeaderView: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    var body: some View {
        HStack(alignment: .bottom, spacing: 24) {
            ArtworkView(url: player.currentSong?.url, size: 200)
                .shadow(color: .black.opacity(0.4), radius: 16, y: 8)

            VStack(alignment: .leading, spacing: 8) {
                Text(eyebrow)
                    .font(.caption.bold())
                    .foregroundColor(Theme.secondaryText(scheme))
                Text(title)
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                Text(subtitle)
                    .font(.title3)
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
            }
            Spacer()
        }
    }

    private var eyebrow: String {
        if player.currentSong != nil { return "NOW PLAYING" }
        if player.selectedFolderURL != nil { return "FOLDER" }
        return "WELCOME"
    }

    private var title: String {
        if let s = player.currentSong { return s.title }
        if let name = player.selectedFolderName { return name }
        if player.folderURL != nil { return "All Songs" }
        return "Pick a folder to get started"
    }

    private var subtitle: String {
        if let s = player.currentSong {
            return s.album.isEmpty ? s.artist : "\(s.artist) • \(s.album)"
        }
        if player.folderURL != nil {
            return "\(player.displayedSongs.count) songs"
        }
        return "Choose a music folder to see your songs here"
    }
}
