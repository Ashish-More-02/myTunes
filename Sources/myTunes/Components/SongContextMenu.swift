import SwiftUI

/// The right-click menu for a song, shared by the Library list, Search results
/// and the sidebar tree:
///
///     Play
///     Add to Queue
///     ─────────────
///     Move Up / Move Down      (only if `reorder` is given)
///     ─────────────
///     Reveal in Finder
///     ─────────────
///     Delete "…"…              (only if `allowsDelete`)
///
/// The Queue screen has its own menu (see `QueueView`).
struct SongContextMenu: View {
    /// Up/down actions for lists the user can reorder.
    struct Reorder {
        let canMoveUp: Bool
        let canMoveDown: Bool
        let moveUp: () -> Void
        let moveDown: () -> Void
    }

    let song: Song
    let player: MusicPlayer
    /// What "Play" does; each list decides which songs become the queue.
    let onPlay: () -> Void
    var reorder: Reorder? = nil
    var allowsDelete: Bool = true

    var body: some View {
        Button(action: onPlay) {
            Label("Play", systemImage: "play")
                .labelStyle(.titleAndIcon)
        }
        Button {
            player.addToQueue(song)
        } label: {
            Label("Add to Queue", systemImage: "text.badge.plus")
                .labelStyle(.titleAndIcon)
        }
        if let reorder {
            Divider()
            Button {
                withAnimation(.listReorder) { reorder.moveUp() }
            } label: {
                Label("Move Up", systemImage: "arrow.up")
                    .labelStyle(.titleAndIcon)
            }
            .disabled(!reorder.canMoveUp)
            Button {
                withAnimation(.listReorder) { reorder.moveDown() }
            } label: {
                Label("Move Down", systemImage: "arrow.down")
                    .labelStyle(.titleAndIcon)
            }
            .disabled(!reorder.canMoveDown)
        }
        Divider()
        Button {
            player.revealInFinder(song.url)
        } label: {
            Label("Reveal in Finder", systemImage: "folder")
                .labelStyle(.titleAndIcon)
        }
        if allowsDelete {
            Divider()
            Button(role: .destructive) {
                confirmTrash(
                    title: "Delete \"\(song.title)\"?",
                    info: "The file will be moved to the Trash."
                ) {
                    player.deleteSong(song)
                }
            } label: {
                Label("Delete \"\(song.title)\"…", systemImage: "trash")
                    .labelStyle(.titleAndIcon)
            }
        }
    }
}
