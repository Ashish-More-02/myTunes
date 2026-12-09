import Foundation

/// Reading and writing the player's saved state.
///
/// - Small preferences (selection, orders, default volume) live in `UserDefaults`
///   under the keys in `PreferenceKeys`.
/// - The scanned library (folder + songs) lives in a JSON cache via `LibraryStore`.
extension MusicPlayer {

    // MARK: - Library cache

    func saveSnapshot() {
        LibraryStore.shared.save(.init(folderURL: folderURL, songs: songs))
    }

    // MARK: - Selected folder

    func loadSelection() {
        let s = UserDefaults.standard.string(forKey: PreferenceKeys.selectedFolderURL) ?? ""
        if s.isEmpty { selectedFolderURL = nil }
        else { selectedFolderURL = URL(fileURLWithPath: s) }
    }

    func persistSelection() {
        UserDefaults.standard.set(selectedFolderURL?.path ?? "", forKey: PreferenceKeys.selectedFolderURL)
    }

    // MARK: - Custom orders

    func loadFolderOrder() {
        if let saved = URLOrderStore.load(forKey: PreferenceKeys.folderOrder) {
            folderOrder = saved
        }
    }

    func saveFolderOrder() {
        URLOrderStore.save(folderOrder, forKey: PreferenceKeys.folderOrder)
    }

    func loadSongOrder() {
        if let saved = URLOrderStore.load(forKey: PreferenceKeys.songOrder) {
            songOrder = saved
        }
    }

    func saveSongOrder() {
        URLOrderStore.save(songOrder, forKey: PreferenceKeys.songOrder)
    }

    // MARK: - Volume

    /// Applies the "Default volume" from Settings, if the user has ever set one.
    func loadDefaultVolume() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: PreferenceKeys.defaultVolume) == nil { return }
        let v = defaults.double(forKey: PreferenceKeys.defaultVolume)
        volume = Float(min(max(0, v), 1))
    }
}
