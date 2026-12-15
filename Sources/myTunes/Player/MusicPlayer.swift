import SwiftUI
import AVFoundation

/// The app's single source of truth: library contents, browsing selection,
/// custom orderings, the playback queue and the audio player itself.
///
/// Views observe this object; they never touch the file system or `AVAudioPlayer`
/// directly. Behaviour is split across extensions by concern:
///
/// | File                              | Concern                                         |
/// |-----------------------------------|-------------------------------------------------|
/// | `MusicPlayer.swift`               | Published state, stored properties, init        |
/// | `MusicPlayer+Playback.swift`      | Play / pause / next / previous / seek, timer    |
/// | `MusicPlayer+Queue.swift`         | Add / remove / reorder queue items              |
/// | `MusicPlayer+Library.swift`       | Choose folder, scan, rescan, forget, watching   |
/// | `MusicPlayer+Browsing.swift`      | Folder tree + what the song list shows          |
/// | `MusicPlayer+Ordering.swift`      | User-defined folder and song order              |
/// | `MusicPlayer+FileOperations.swift`| Create / delete / move files and folders        |
/// | `MusicPlayer+Persistence.swift`   | UserDefaults + library cache read/write         |
/// | `PlaybackProgress.swift`          | Playback position, observed only by the seek bar|
@MainActor
final class MusicPlayer: NSObject, ObservableObject {

    // MARK: - Library

    /// Every song found under `folderURL`, at any depth.
    @Published var songs: [Song] = []
    /// Every subfolder under `folderURL`, at any depth, sorted by path.
    @Published var folders: [URL] = []
    /// The library root the user chose. `nil` until a folder is picked.
    @Published var folderURL: URL? = nil
    /// `true` while the initial scan of a newly chosen folder is running.
    @Published var isLoading = false
    /// Rescan automatically when files change on disk.
    @Published var autoWatchEnabled: Bool = true {
        didSet {
            if autoWatchEnabled { startWatching() } else { stopWatching() }
        }
    }

    // MARK: - Browsing

    /// The folder whose songs the Library screen shows; `nil` means "All Songs".
    @Published var selectedFolderURL: URL? = nil {
        didSet { persistSelection() }
    }
    /// Custom subfolder order, keyed by parent folder.
    @Published var folderOrder: [URL: [URL]] = [:]
    /// Custom song order, keyed by the folder being viewed (see `displayedScopeKey`).
    @Published var songOrder: [URL: [URL]] = [:]

    // MARK: - Playback

    /// Snapshot of the song list taken when playback starts. Kept separate from
    /// `songs` so browsing to another folder mid-play doesn't disturb auto-advance.
    @Published var playbackQueue: [Song] = []
    /// Index into `playbackQueue` of the song currently loaded, if any.
    @Published var currentIndex: Int? = nil
    @Published var isPlaying = false
    /// The playback position, in its own object so its frequent updates only
    /// redraw the seek bar (see `PlaybackProgress`).
    let progress = PlaybackProgress()
    /// Shortcut to `progress.currentTime`; setting it doesn't publish this object.
    var currentTime: TimeInterval {
        get { progress.currentTime }
        set { progress.update(newValue) }
    }
    @Published var volume: Float = 0.8 {
        didSet { audioPlayer?.volume = volume }
    }

    // MARK: - Internal machinery
    // Internal (not private) only so the extensions in sibling files can reach them.
    // Views must not use these.

    var audioPlayer: AVAudioPlayer?
    var progressTimer: Timer?
    var folderWatcher: FolderWatcher?

    // MARK: - Lifecycle

    override init() {
        super.init()
        loadSelection()
        loadFolderOrder()
        loadSongOrder()
        loadDefaultVolume()
        restoreCachedLibrary()
    }

    // MARK: - Convenience

    var currentSong: Song? {
        guard let i = currentIndex, playbackQueue.indices.contains(i) else { return nil }
        return playbackQueue[i]
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
