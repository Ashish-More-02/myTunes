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
        Button("Play", action: onPlay)
        Button("Add to Queue") {
            player.addToQueue(song)
        }
        if let reorder {
            Divider()
            Button("Move Up") {
                withAnimation(.listReorder) { reorder.moveUp() }
            }
            .disabled(!reorder.canMoveUp)
            Button("Move Down") {
                withAnimation(.listReorder) { reorder.moveDown() }
            }
            .disabled(!reorder.canMoveDown)
        }
        Divider()
        Button("Reveal in Finder") {
            player.revealInFinder(song.url)
        }
        if allowsDelete {
            Divider()
            Button("Delete \"\(song.title)\"…", role: .destructive) {
                confirmTrash(
                    title: "Delete \"\(song.title)\"?",
                    info: "The file will be moved to the Trash."
                ) {
                    player.deleteSong(song)
                }
            }
        }
    }
}
