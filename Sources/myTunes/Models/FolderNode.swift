import Foundation

/// One folder in the sidebar's folder tree, with its (ordered) subfolders and
/// the songs that live directly inside it.
struct FolderNode: Identifiable, Hashable {
    var id: URL { url }
    let url: URL
    let name: String
    /// `true` for the library root, shown as "All Songs".
    let isRoot: Bool
    let subfolders: [FolderNode]
    let songs: [Song]

    /// Songs in this folder plus every folder below it.
    var totalSongCount: Int {
        songs.count + subfolders.reduce(0) { $0 + $1.totalSongCount }
    }
}
