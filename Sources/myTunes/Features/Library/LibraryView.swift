import SwiftUI
import AppKit

/// The main "Library" screen: a search bar on top, then either the selected
/// folder's songs (with a now-playing header) or search results while typing.
struct LibraryView: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @State private var searchText = ""
    @FocusState private var searchFocused: Bool
    /// Edit Order mode for the song list; left when the folder changes or a search starts.
    @State private var isEditingOrder = false
    /// Held in `@State` (not `@StateObject`) so drag updates don't redraw this screen.
    @State private var reorder = SongReorderController()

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
        .onChange(of: player.selectedFolderURL) { _ in isEditingOrder = false }
        .onChange(of: searchText) { text in if !text.isEmpty { isEditingOrder = false } }
        .onChange(of: isEditingOrder) { _ in reorder.cancel() }
        .onAppear { reorder.player = player }
    }

    private var libraryContent: some View {
        let displayed = player.displayedSongs
        return GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                scrollContent(displayed)
                // The song being dragged floats above the list (see SongReorderController).
                FloatingSongCard(controller: reorder, scheme: scheme)
            }
            .onAppear {
                reorder.viewport = CGRect(origin: .zero, size: geo.size)
            }
            .onChange(of: geo.size) { size in
                reorder.viewport = CGRect(origin: .zero, size: size)
            }
        }
        .coordinateSpace(name: SongReorderController.space)
    }

    private func scrollContent(_ displayed: [Song]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LibraryHeaderView(player: player, scheme: scheme)
                    .padding(.horizontal, 32)
                    .padding(.top, 32)

                if !displayed.isEmpty {
                    LibrarySongList(player: player, songs: displayed, scheme: scheme, isEditing: $isEditingOrder, reorder: reorder)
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
            // Gives Edit Order's auto-scroll direct access to the scroll view.
            .background(ScrollViewFinder { reorder.scrollView = $0 })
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
            LineIcon(systemName: "folder.badge.plus", size: 38, weight: .light)
                .foregroundColor(Theme.text(scheme))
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
///
/// "Edit Order" switches the list into a mode where songs are rearranged by
/// dragging; each change is saved right away for the folder being viewed.
private struct LibrarySongList: View {
    @ObservedObject var player: MusicPlayer
    /// Snapshot of `player.displayedSongs`, also used as the queue when playing.
    let songs: [Song]
    let scheme: ColorScheme
    @Binding var isEditing: Bool
    @ObservedObject var reorder: SongReorderController

    var body: some View {
        let rows = displayedRows
        return VStack(spacing: 0) {
            editBar
                .padding(.bottom, 8)

            SongListHeader(scheme: scheme)

            ForEach(Array(rows.enumerated()), id: \.element.id) { index, song in
                row(song, at: index, count: rows.count)
            }
        }
        .onPreferenceChange(SongRowFramesKey.self) { frames in
            // Preference callbacks run on the main thread.
            MainActor.assumeIsolated { reorder.rowFrames = frames }
        }
    }

    /// `songs`, or while a song is being dragged, the drag's live order
    /// (which isn't saved to the player until the drop).
    private var displayedRows: [Song] {
        guard let order = reorder.liveOrder else { return songs }
        var byURL = Dictionary(songs.map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
        var result = order.compactMap { byURL.removeValue(forKey: $0) }
        // Songs that appeared mid-drag (e.g. a rescan) go at the end.
        if !byURL.isEmpty { result += songs.filter { byURL[$0.url] != nil } }
        return result
    }

    // MARK: - Edit bar

    private var editBar: some View {
        HStack(spacing: 10) {
            if isEditing {
                Image(systemName: "hand.draw")
                    .foregroundColor(Theme.accent(scheme))
                Text("Drag songs to rearrange them. The order is saved for this folder.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(2)
                Spacer()
                Button("Reset Order") {
                    confirmResetOrder()
                }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                .disabled(!player.hasCustomSongOrder(scopeKey: player.displayedScopeKey))
                .help("Go back to the default order for this folder")
                Button("Done") {
                    withAnimation(.easeInOut(duration: 0.2)) { isEditing = false }
                }
                .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
                .keyboardShortcut(.defaultAction)
            } else {
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isEditing = true }
                } label: {
                    Label("Edit Order", systemImage: "arrow.up.arrow.down")
                }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                .disabled(songs.count < 2)
                .help("Rearrange the songs in this folder by dragging")
            }
        }
        .frame(minHeight: 36)
    }

    private func confirmResetOrder() {
        let alert = NSAlert()
        alert.messageText = "Reset the song order?"
        alert.informativeText = "Songs in this folder will go back to their default order. Your files are not changed."
        alert.addButton(withTitle: "Reset Order")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            withAnimation(.listReorder) {
                player.resetSongOrder(scopeKey: player.displayedScopeKey)
            }
        }
    }

    // MARK: - Rows

    @ViewBuilder
    private func row(_ song: Song, at index: Int, count: Int) -> some View {
        let base = SongRow(
            index: index,
            song: song,
            isCurrent: player.currentSong?.url == song.url,
            isPlaying: player.currentSong?.url == song.url && player.isPlaying,
            scheme: scheme,
            player: player,
            onTap: {
                if player.currentSong?.url == song.url {
                    player.togglePlayPause()
                } else {
                    player.play(song, in: songs)
                }
            },
            isReordering: isEditing,
            isBeingDragged: isEditing && reorder.dragging?.url == song.url
        )
        .contextMenu {
            SongContextMenu(
                song: song,
                player: player,
                onPlay: { player.play(song, in: songs) },
                reorder: .init(
                    canMoveUp: index != 0,
                    canMoveDown: index != count - 1,
                    moveUp: { player.moveSongUp(song, scopeKey: player.displayedScopeKey) },
                    moveDown: { player.moveSongDown(song, scopeKey: player.displayedScopeKey) }
                )
            )
        }

        if isEditing {
            base
                .reportsSongRowFrame(song.url)
                .songReorderDrag(song, controller: reorder)
        } else {
            base.draggable(song.url)
        }
    }
}
