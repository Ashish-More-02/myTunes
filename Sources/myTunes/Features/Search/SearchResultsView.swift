import SwiftUI

/// Songs from the whole library matching `query` in title, artist or album
/// (case-insensitive). Shown in place of the Library list while searching.
struct SearchResultsView: View {
    @ObservedObject var player: MusicPlayer
    let query: String
    let scheme: ColorScheme
    let onDismiss: () -> Void

    var body: some View {
        let list = Self.matches(for: query, in: player.songs)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(list.isEmpty ? "No results" : "\(list.count) result\(list.count == 1 ? "" : "s")")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.secondaryText(scheme))
                Spacer()
                Button("Close") { onDismiss() }
                    .buttonStyle(CapsulePillButtonStyle(variant: .accent, scheme: scheme))
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 12)

            Divider().background(Theme.secondaryText(scheme).opacity(0.2))

            if list.isEmpty {
                emptyState
            } else {
                results(list)
            }
        }
        .themedSurface(.window, scheme: scheme)
    }

    // MARK: - Pieces

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 36))
                .foregroundColor(Theme.secondaryText(scheme).opacity(0.6))
            Text("Nothing matches \"\(query)\"")
                .font(.title3)
                .foregroundColor(Theme.secondaryText(scheme))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func results(_ list: [Song]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.element.id) { index, song in
                    SongRow(
                        index: index,
                        song: song,
                        isCurrent: player.currentSong?.url == song.url,
                        isPlaying: player.currentSong?.url == song.url && player.isPlaying,
                        scheme: scheme,
                        player: player
                    ) {
                        player.play(song, in: list)
                    }
                    .draggable(song.url)
                    .contextMenu {
                        SongContextMenu(
                            song: song,
                            player: player,
                            onPlay: { player.play(song, in: list) },
                            allowsDelete: false
                        )
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Matching

    /// Songs whose title, artist or album contains `query` (trimmed, case-insensitive).
    static func matches(for query: String, in songs: [Song]) -> [Song] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return songs.filter { s in
            s.title.lowercased().contains(q)
                || s.artist.lowercased().contains(q)
                || s.album.lowercased().contains(q)
        }
    }
}
