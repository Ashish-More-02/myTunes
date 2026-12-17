import SwiftUI

/// One folder in the sidebar tree, plus (when expanded) its subfolders and songs,
/// rendered recursively.
///
/// Interactions:
/// - Click selects the folder for the Library screen.
/// - Drag a folder onto a sibling to reorder; drag a song (or Finder audio file)
///   onto a folder to move the file there.
/// - Right-click for new subfolder / reveal / move up-down / delete.
struct FolderTreeNodeView: View {
    let node: FolderNode
    let depth: Int
    @ObservedObject var player: MusicPlayer
    @Binding var expanded: Set<URL>
    @Binding var nav: NavItem
    let scheme: ColorScheme
    let onRequestNewFolder: (URL) -> Void

    @State private var hover = false
    @State private var isTargeted = false

    /// Horizontal indent per tree level.
    static let indentPerLevel: CGFloat = 14

    private var isExpanded: Bool { expanded.contains(node.url) }
    private var hasChildren: Bool { !node.subfolders.isEmpty || !node.songs.isEmpty }

    private var isSelected: Bool {
        nav == .library &&
        ((node.isRoot && player.selectedFolderURL == nil) ||
         (!node.isRoot && player.selectedFolderURL?.path == node.url.path))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            folderRow
                .contextMenu { folderMenu }

            if isExpanded {
                ForEach(node.subfolders) { sub in
                    FolderTreeNodeView(
                        node: sub,
                        depth: depth + 1,
                        player: player,
                        expanded: $expanded,
                        nav: $nav,
                        scheme: scheme,
                        onRequestNewFolder: onRequestNewFolder
                    )
                }
                ForEach(node.songs) { song in
                    songRow(song)
                }
            }
        }
    }

    // MARK: - Folder row

    private var folderRow: some View {
        HStack(spacing: 4) {
            Color.clear.frame(width: CGFloat(depth) * Self.indentPerLevel, height: 1)

            Group {
                if hasChildren {
                    ChromeButton(size: 18, radius: Theme.R.xs, scheme: scheme) {
                        toggleExpand()
                    } label: {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.secondaryText(scheme))
                    }
                } else {
                    Color.clear.frame(width: 18, height: 18)
                }
            }

            Image(systemName: node.isRoot ? "music.note.house" : "folder")
                .font(.system(size: 15))
                .symbolRenderingMode(.monochrome)
                .foregroundColor(isSelected ? Theme.accent(scheme) : Theme.secondaryText(scheme))
                .frame(width: 20)

            Text(node.isRoot ? "All Songs" : node.name)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? Theme.accent(scheme) : Theme.text(scheme))
                .lineLimit(1)

            Spacer(minLength: 4)

            Text("\(node.totalSongCount)")
                .font(.caption.monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .squircle(rowBackground, radius: Theme.R.md)
        .squircleStroke(isTargeted ? Theme.accent(scheme) : Color.clear, lineWidth: 1.5, radius: Theme.R.md)
        .contentShape(Squircle(radius: Theme.R.md))
        .onHover { hover = $0 }
        .onTapGesture { selectFolder() }
        .draggable(node.url)
        .dropDestination(for: URL.self) { urls, _ in
            handleDrop(urls)
            return true
        } isTargeted: { isTargeted = $0 }
    }

    @ViewBuilder
    private var folderMenu: some View {
        Button {
            onRequestNewFolder(node.url)
        } label: {
            Label("New Subfolder…", systemImage: "folder.badge.plus")
                .labelStyle(.titleAndIcon)
        }
        Button {
            player.revealInFinder(node.url)
        } label: {
            Label("Reveal in Finder", systemImage: "folder")
                .labelStyle(.titleAndIcon)
        }
        if !node.isRoot {
            Divider()
            Button { player.moveFolderUp(node.url) } label: {
                Label("Move Up", systemImage: "arrow.up")
                    .labelStyle(.titleAndIcon)
            }
            Button { player.moveFolderDown(node.url) } label: {
                Label("Move Down", systemImage: "arrow.down")
                    .labelStyle(.titleAndIcon)
            }
            Divider()
            Button(role: .destructive) {
                confirmTrash(
                    title: "Delete \"\(node.name)\"?",
                    info: "The folder and everything inside it will be moved to the Trash."
                ) {
                    player.deleteFolder(node.url)
                }
            } label: {
                Label("Delete \"\(node.name)\"…", systemImage: "trash")
                    .labelStyle(.titleAndIcon)
            }
        }
    }

    private var rowBackground: Color {
        if isSelected { return Theme.hover(scheme) }
        if hover { return Theme.hover(scheme).opacity(0.6) }
        return Color.clear
    }

    // MARK: - Song rows

    private func songRow(_ song: Song) -> some View {
        SidebarSongRow(
            song: song,
            depth: depth + 1,
            isCurrent: player.currentSong?.url == song.url,
            isPlaying: player.currentSong?.url == song.url && player.isPlaying,
            scheme: scheme,
            player: player
        ) {
            playFromThisFolder(song)
        }
        .draggable(song.url)
        .contextMenu {
            SongContextMenu(song: song, player: player, onPlay: { playFromThisFolder(song) })
        }
    }

    /// Plays `song` with every song in this folder (recursively) as the queue.
    private func playFromThisFolder(_ song: Song) {
        let queue = player.songsRecursivelyIn(node.url)
        if let s = queue.first(where: { $0.url == song.url }) {
            player.play(s, in: queue)
        }
    }

    // MARK: - Actions

    private func toggleExpand() {
        if isExpanded { expanded.remove(node.url) }
        else { expanded.insert(node.url) }
    }

    private func selectFolder() {
        player.selectedFolderURL = node.isRoot ? nil : node.url
        nav = .library
    }

    /// Folders dropped from the same parent are reordered after this one;
    /// files are moved into this folder on disk. The folder's expanded state is
    /// left as it was.
    private func handleDrop(_ urls: [URL]) {
        let fm = FileManager.default
        for url in urls {
            if fm.isExistingDirectory(url) {
                if url.deletingLastPathComponent().path == node.url.deletingLastPathComponent().path,
                   !node.isRoot {
                    player.reorderFolder(url, after: node.url)
                }
            } else if fm.fileExists(atPath: url.path) {
                let target = node.url
                Task { await player.moveSong(fromURL: url, toFolder: target) }
            }
        }
    }
}
