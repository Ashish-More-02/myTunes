import SwiftUI

/// The left column: app header, screen navigation, "Choose Folder", and the
/// expandable folder tree. Also owns the "New Folder" prompt.
struct SidebarView: View {
    @ObservedObject var player: MusicPlayer
    /// Not observed here: `UpdateNoticeView` observes it, so only the notice redraws.
    let updates: UpdateState
    @Binding var nav: NavItem
    let scheme: ColorScheme

    /// Folders currently expanded in the tree.
    @State private var expanded: Set<URL> = []
    @State private var showNewFolder = false
    @State private var newFolderName = ""
    @State private var newFolderParent: URL? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            appHeader
            navigation
            chooseFolderButton

            Divider()
                .background(Theme.secondaryText(scheme).opacity(0.3))
                .padding(.horizontal, 12)

            foldersHeader
            folderTree

            if player.isLoading {
                loadingIndicator
            }

            UpdateNoticeView(updates: updates, scheme: scheme)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .themedSurface(.panel, scheme: scheme)
        .onAppear {
            if let root = player.folderURL {
                expanded.insert(root)
            }
        }
        .alert("New Folder", isPresented: $showNewFolder) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") { createRequestedFolder() }
            Button("Cancel", role: .cancel) {
                newFolderName = ""
            }
        } message: {
            Text(newFolderParent.map { "Inside \($0.lastPathComponent)" } ?? "")
        }
    }

    // MARK: - Sections

    private var appHeader: some View {
        HStack(spacing: 10) {
            AppLogo {
                Image(systemName: "music.note.list")
                    .font(.title2)
                    .foregroundColor(Theme.accent(scheme))
            }
            .frame(width: 34, height: 34)
            .squircleClip(radius: Theme.R.sm)
            .squircleStroke(Theme.secondaryText(scheme).opacity(0.15), radius: Theme.R.sm)

            Text("myTunes")
                .font(.title3.bold())
                .foregroundColor(Theme.text(scheme))
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var navigation: some View {
        VStack(spacing: 4) {
            NavRow(icon: "music.note.house.fill", tint: Theme.musicPink, label: "Library",
                   isActive: nav == .library, scheme: scheme) {
                nav = .library
            }
            NavRow(icon: "music.note.list", tint: .orange, label: queueLabel,
                   isActive: nav == .queue, scheme: scheme) {
                nav = .queue
            }
            NavRow(icon: "gearshape.fill", tint: .gray, label: "Settings",
                   isActive: nav == .settings, scheme: scheme) {
                nav = .settings
            }
        }
        .padding(.horizontal, 12)
    }

    private var queueLabel: String {
        player.playbackQueue.isEmpty ? "Queue" : "Queue (\(player.playbackQueue.count))"
    }

    private var chooseFolderButton: some View {
        Button(action: { player.pickFolder() }) {
            HStack(spacing: 10) {
                Image(systemName: "folder.fill.badge.plus")
                    .font(.system(size: 17, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundColor(Theme.accent(scheme))
                Text("Choose Folder")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
            }
            .padding(.vertical, 11)
            .padding(.horizontal, 14)
            .foregroundColor(Theme.text(scheme))
            .squircle(Theme.hover(scheme), radius: Theme.R.md)
            .squircleStroke(Theme.secondaryText(scheme).opacity(0.12), radius: Theme.R.md)
            .contentShape(Squircle(radius: Theme.R.md))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }

    private var foldersHeader: some View {
        HStack {
            Text("FOLDERS").font(.caption.bold())
            Spacer()
            if player.folderURL != nil {
                ChromeButton(size: 24, radius: Theme.R.xs, scheme: scheme) {
                    requestNewFolder(in: player.folderURL)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                }
                .help("New folder at root")
            }
        }
        .foregroundColor(Theme.secondaryText(scheme))
        .padding(.horizontal, 16)
    }

    private var folderTree: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 1) {
                if let tree = player.tree {
                    FolderTreeNodeView(
                        node: tree,
                        depth: 0,
                        player: player,
                        expanded: $expanded,
                        nav: $nav,
                        scheme: scheme,
                        onRequestNewFolder: { parent in requestNewFolder(in: parent) }
                    )
                } else {
                    Text("No folder selected").font(.caption)
                        .foregroundColor(Theme.secondaryText(scheme))
                        .padding(.horizontal, 16)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 12)
        }
    }

    private var loadingIndicator: some View {
        HStack(spacing: 8) {
            ProgressView().scaleEffect(0.7)
            Text("Loading...")
                .font(.caption)
                .foregroundColor(Theme.secondaryText(scheme))
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    // MARK: - New folder

    private func requestNewFolder(in parent: URL?) {
        newFolderParent = parent
        newFolderName = ""
        showNewFolder = true
    }

    private func createRequestedFolder() {
        if let parent = newFolderParent ?? player.folderURL {
            if let created = player.createSubfolder(in: parent, named: newFolderName) {
                expanded.insert(parent)
                expanded.insert(created)
            }
        }
        newFolderName = ""
    }
}
