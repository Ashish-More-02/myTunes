import SwiftUI

/// The main "Library" screen: a search bar on top, then either the selected
/// folder's songs (with a now-playing header) or search results while typing.
struct LibraryView: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @State private var searchText = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            SearchBar(text: $searchText, focused: $searchFocused, scheme: scheme)
                .padding(.horizontal, 32)
                .padding(.top, 24)
                .padding(.bottom, searchText.isEmpty ? 8 : 16)

            if searchText.isEmpty {
                libraryContent
            } else {
                SearchResultsView(player: player, query: searchText, scheme: scheme) {
                    searchText = ""
                    searchFocused = false
                }
            }
        }
    }

    private var libraryContent: some View {
        let displayed = player.displayedSongs
        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LibraryHeaderView(player: player, scheme: scheme)
                    .padding(.horizontal, 32)
                    .padding(.top, 32)

                if !displayed.isEmpty {
                    LibrarySongList(player: player, songs: displayed, scheme: scheme)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 32)
                } else if player.folderURL != nil {
                    Text("No songs in this folder. Drop audio files onto a folder in the sidebar to add them.")
                        .font(.title3)
                        .foregroundColor(Theme.secondaryText(scheme))
                        .padding(32)
                } else if !player.isLoading {
                    NoLibraryPrompt(player: player, scheme: scheme)
                        .padding(.horizontal, 32)
                }
            }
        }
    }
}

/// Shown on the Library screen when no music folder has been chosen yet,
/// e.g. after the user skipped the welcome guide.
private struct NoLibraryPrompt: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @AppStorage(PreferenceKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false

    var body: some View {
        VStack(spacing: 16) {
            IconBadge(systemName: "folder.fill.badge.plus", color: .blue, size: 56)
            Text("No music folder yet")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Theme.text(scheme))
            Text("Choose the folder on your Mac where you keep your music. myTunes will find every song inside it, including in subfolders.")
                .font(.system(size: 14))
                .foregroundColor(Theme.secondaryText(scheme))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
            HStack(spacing: 10) {
                Button("Show Welcome Guide") {
                    withAnimation(.easeInOut(duration: 0.25)) { hasCompletedOnboarding = false }
                }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                Button {
                    player.pickFolder()
                } label: {
                    Label("Choose Music Folder…", systemImage: "folder")
                }
                .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
            }
            .padding(.top, 4)
        }
        .padding(36)
        .frame(maxWidth: .infinity)
        .themedSurface(.panel, scheme: scheme, radius: Theme.R.xl)
        .squircleStroke(Theme.divider(scheme), radius: Theme.R.xl)
    }
}

/// The songs of the selected folder, in the user's custom order, with
/// play / queue / reorder / reveal / delete actions.
private struct LibrarySongList: View {
    @ObservedObject var player: MusicPlayer
    /// Snapshot of `player.displayedSongs`, also used as the queue when playing.
    let songs: [Song]
    let scheme: ColorScheme

    var body: some View {
        VStack(spacing: 0) {
            SongListHeader(scheme: scheme)

            ForEach(Array(songs.enumerated()), id: \.element.id) { index, song in
                SongRow(
                    index: index,
                    song: song,
                    isCurrent: player.currentSong?.url == song.url,
                    isPlaying: player.currentSong?.url == song.url && player.isPlaying,
                    scheme: scheme,
                    player: player
                ) {
                    if player.currentSong?.url == song.url {
                        player.togglePlayPause()
                    } else {
                        player.play(song, in: songs)
                    }
                }
                .draggable(song.url)
                .contextMenu {
                    SongContextMenu(
                        song: song,
                        player: player,
                        onPlay: { player.play(song, in: songs) },
                        reorder: .init(
                            canMoveUp: index != 0,
                            canMoveDown: index != songs.count - 1,
                            moveUp: { player.moveSongUp(song, scopeKey: player.displayedScopeKey) },
                            moveDown: { player.moveSongDown(song, scopeKey: player.displayedScopeKey) }
                        )
                    )
                }
            }
        }
    }
}
