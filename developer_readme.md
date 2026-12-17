# myTunes — Developer Guide

A SwiftUI macOS music player. Point it at a folder, get a clean, native player with a folder tree, queue, artwork, and keyboard shortcuts. **Bring Your Own Music**: works fully offline, no telemetry. The only network request is the optional update check (see *Update check* below).

## Quick start

```bash
cd ~/Desktop/myTunes
swift build           # quick dev build (debug)
./build_app.sh        # release build, wrapped into myTunes.app (+ icon)
open myTunes.app
```

Requires macOS 13.0 or later. Plain Swift Package (no Xcode project); SwiftPM picks up every `.swift` file under `Sources/myTunes/` automatically, so new files and folders need no registration.

## Free and Pro builds

This repo is the free, open-source app (MIT, see `LICENSE`). Paid "myTunes Pro" features live in a separate private package, `myTunes-Pro`, which is not part of this repo.

- `Package.swift` includes it only when it is checked out next to this repo (`../myTunes-Pro`). Then the app links `MyTunesPro` and compiles with the `PREMIUM` flag.
- Code that uses Pro features is wrapped in `#if PREMIUM … #endif`. Without the private package, that code is skipped and you get the free app. **Contributors don't need anything extra: `swift build` just works.**
- `MYTUNES_FREE=1 swift build` (or `./build_app.sh`) forces a free build when the Pro package is present. Build both before a release to be sure the free app still compiles.
- In Pro builds, `build_app.sh` compiles the build day into the app (it fills in `BuildDate.swift` in the private package, then restores it). Pro licenses cover versions built on or before their "updates until" date.
- Pro builds add **Settings → myTunes Pro** at the top of Settings (`ProSettingsSection.swift`): the license key only, stored in UserDefaults as `proLicenseKey`, and an "Explore all Pro features" row.
- **Pro features live on their own page** (`Features/Pro/ProFeaturesView.swift`), which `SettingsView` shows in place of the settings list. They're never added to the normal Settings sections. Without a license, the page is a preview.
- Pro window styles: `ThemeStyle+Pro.swift` and `Features/Pro/ProThemesGrid.swift`. `ThemeStyle` is a struct, not an enum, so styles can come from outside the app. `resolve(...)` ignores a Pro style without a valid license.
- Root views (each window or panel) read the scheme and style with `@CurrentAppearance`, never from the preferences directly. It also watches the license, so a removed license takes effect everywhere at once.

## Project layout

```
myTunes/
├── Package.swift                 # Swift Package, executable target "myTunes"
├── Info.plist                    # Bundle metadata for the .app (version: keep in step with the release tag)
├── build_app.sh                  # Release build → myTunes.app (+ AppIcon.icns), ad-hoc signed
├── assets/                       # App icon source + screenshots
├── docs/RELEASING.md             # How to cut a GitHub release
└── Sources/myTunes/
    ├── App/                      # Entry point and root layout
    ├── Models/                   # Plain data types
    ├── Services/                 # Disk, scanning, persistence (no UI)
    ├── Player/                   # MusicPlayer: the app's state + behaviour
    ├── Theme/                    # Design tokens, styles, glass surfaces
    ├── Components/               # Reusable views used by several screens
    ├── Features/                 # One folder per screen / area of the UI
    └── Support/                  # Small cross-cutting helpers
```

### File by file

| Folder | File | What's in it |
|---|---|---|
| **App** | `MyTunesApp.swift` | `@main`: owns the single `MusicPlayer` and `UpdateState`; the main `WindowGroup`, the Features `Window`, the menu-bar `MenuBarExtra`, and the Check for Updates… menu command |
| | `ContentView.swift` | Root layout: sidebar · selected screen · player bar, or the full-window welcome guide until it is finished |
| | `NavItem.swift` | The screens: `.library`, `.queue`, `.settings` |
| **Models** | `Song.swift` | `Song` model (Codable, equality by URL, `relocated(to:)`). No artwork: see `ArtworkCache` |
| | `Song+Metadata.swift` | Reading title / artist / album / duration / artwork from files (AVFoundation) |
| | `FolderNode.swift` | One node of the sidebar folder tree |
| | `AudioFormat.swift` | Supported extensions: mp3, m4a, wav, aac, flac, aiff, aif |
| | `RepeatMode.swift` | `.off` / `.all` / `.one`, with icon and tooltip text |
| **Services** | `LibraryScanner.swift` | Recursive folder scan → sorted song + folder URLs |
| | `LibraryStore.swift` | JSON library cache at `~/Library/Application Support/myTunes/library.json` |
| | `PlaybackStateStore.swift` | Saved queue + position at `~/Library/Application Support/myTunes/playback.json` |
| | `URLOrderStore.swift` | Saves/loads `[URL: [URL]]` orderings in UserDefaults |
| | `ArtworkCache.swift` | In-memory album-art cache; each `ArtworkView` loads its own image |
| | `FolderWatcher.swift` | FSEvents wrapper; fires when the music folder changes |
| | `UpdateChecker.swift` | `AppVersion` (parse + compare `v3.1.0`) and the GitHub `/releases/latest` fetch. The app's only network code, with `UpdateInstaller` |
| | `UpdateInstaller.swift` | Install and Relaunch: download the release zip (with progress), unzip with `ditto`, verify bundle id + version + code signature, then a helper shell script swaps the bundle after the app quits and reopens it. Fallback: save to `~/Downloads` |
| | `FileManager+Library.swift` | `myTunesSupportDirectory`, `uniqueDestination`, dir/file checks, `URL.isInside` / `isSameOrInside` |
| **Player** | `MusicPlayer.swift` | Published state, stored properties, `init` |
| | `+Playback.swift` | play / pause / resume / next / previous / stop / seek, progress timer, auto-advance + repeat |
| | `+Shuffle.swift` | shuffle on/off (reorders the queue, keeps the original in `unshuffledQueue`), repeat mode |
| | `+NowPlaying.swift` | Media keys, AirPods and Control Center (`MPRemoteCommandCenter`, `MPNowPlayingInfoCenter`) |
| | `+Resume.swift` | Save / restore the queue and position across launches |
| | `+Queue.swift` | add / remove / reorder / clear the queue |
| | `+Library.swift` | choose folder, initial load, rescan, forget, start/stop watching |
| | `+Browsing.swift` | `displayedSongs`, folder `tree`, `orderedChildren` |
| | `+Ordering.swift` | custom folder order and song order |
| | `+FileOperations.swift` | create folder, move song, delete song/folder (to Trash) |
| | `+Persistence.swift` | UserDefaults reads/writes + `saveSnapshot()` |
| **Theme** | `Theme.swift` | Palette, radii (`Theme.R`), semantic colours, `Animation.listReorder` |
| | `ThemeStyle.swift` | Solid / glass styles per scheme + `\.themeStyle` environment value |
| | `CurrentAppearance.swift` | `@CurrentAppearance`: the current scheme and style, for any view. Redraws on preference and license changes |
| | `ThemedSurface.swift` | `.themedSurface(_:scheme:)` modifier (solid colour or blurred glass) |
| | `Squircle.swift` | Continuous-corner shape + `.squircle` / `.squircleStroke` / `.squircleClip` |
| **Components** | `SongRow.swift` | Big song row + `SongListHeader` (`# TITLE DURATION`) |
| | `SongContextMenu.swift` | Shared right-click menu for songs (Library, Search, Sidebar) |
| | `ArtworkView.swift`, `AppLogo.swift`, `IconBadge.swift` | Images and icons |
| | `ChromeButton.swift`, `ButtonStyles.swift`, `SquircleSegmented.swift` | Controls |
| | `TransportControls.swift`, `SeekBar.swift` | Shuffle · previous · play/pause · next · repeat, and the position slider. Shared by the player bar and the menu-bar player |
| **Features/Onboarding** | `OnboardingView.swift` | First-run welcome guide: Welcome → choose music folder → how it works → ready. Skippable |
| **Features/Sidebar** | `SidebarView.swift` | Header, nav, Choose Folder, folder tree, New Folder prompt |
| | `NavRow.swift`, `FolderTreeNodeView.swift`, `SidebarSongRow.swift` | Sidebar rows; the tree handles drag & drop |
| **Features/Library** | `LibraryView.swift` | Search bar + song list of the selected folder |
| | (in `LibraryView.swift`) `NoLibraryPrompt` | Empty state with Choose Music Folder / Show Welcome Guide |
| | `LibraryHeaderView.swift` | Large artwork / "Now Playing" header |
| **Features/Search** | `SearchBar.swift`, `SearchResultsView.swift` | Search field and whole-library results |
| **Features/Queue** | `QueueView.swift` | Up Next list with its own context menu |
| **Features/PlayerBar** | `PlayerBar.swift`, `PlayPauseButton.swift` | Bottom transport bar |
| **Features/MenuBar** | `MenuBarPlayerView.swift` | Menu-bar mini player: artwork, seek bar, controls, Open myTunes / Quit |
| | `MenuBarIcon.swift` | The menu-bar icon: rounded square with a cut-out music note (template image, drawn once) |
| **Features/Settings** | `SettingsView.swift` | Composes the sections |
| | `SettingsComponents.swift` | `SettingsGroup`, `SettingsRow`, `SettingsInfoRow`, `SettingsDivider`, `SettingsButtonRow`, `Keycap` |
| | `Sections/*.swift` | In order: Updates, Appearance, Library, Playback, and the read-only Keyboard / Audio / About groups |
| | `FeaturesWindowView.swift` | The feature list, in its own `Window` scene (id `features`), opened by the ⓘ button at the bottom of Settings |
| **Features/Updates** | `UpdateState.swift` | `@MainActor` state for the update check (status, opt-in daily auto-check, skipped version, app-menu alert). Owned by `MyTunesApp` |
| | `UpdateState+Install.swift` | `install(_:)`: picks Install and Relaunch / Download / View on GitHub and drives `installPhase` |
| | `UpdateNoticeView.swift` | "Update available" card at the bottom of the sidebar; click to install, shows progress |
| **Support** | `PreferenceKeys.swift` | **Every** UserDefaults / `@AppStorage` key |
| | `WindowEventMonitors.swift` | Spacebar play/pause, Esc / click-away to unfocus text fields |
| | `Alerts.swift` | `confirmTrash(...)` dialog |
| | `TimeFormatting.swift` | `TimeInterval.formattedDuration` → `m:ss` |

## Architecture

```
Views (Features/, Components/)
   │  observe @Published state, call methods
   ▼
MusicPlayer (Player/)  ── @MainActor ObservableObject, single source of truth
   │  uses
   ▼
Services (Services/) + Models (Models/)  ── no SwiftUI, no app state
```

- **One state object.** `MyTunesApp` creates a single `MusicPlayer` and passes it to the main window and the menu-bar player, so music keeps playing when the window is closed. It's held in `@State`, not `@StateObject`, so the app's `body` doesn't re-run on every publish; the views observe it themselves. Views never touch `FileManager`, `AVAudioPlayer` or `UserDefaults` directly (except `@AppStorage` for pure UI prefs).
- **`MusicPlayer` is split by concern into extensions** (`MusicPlayer+X.swift`). Swift's `private` is file-scoped, so the few stored properties shared between extensions (`audioPlayer`, `progressTimer`, `folderWatcher`) are `internal` and documented as "not for views". Helpers used by only one extension stay `private` there.
- **Services are pure and stateless** (`enum` namespaces / small classes). They're the place to add tests first.
- **Theme is passed explicitly.** Views take a `scheme: ColorScheme` and ask `Theme` for semantic colours. The solid/glass `ThemeStyle` flows through the environment and is read by `.themedSurface`.

### Key behaviours

- **Folders.** `folders` holds every subfolder at any depth. `tree` builds a `FolderNode` hierarchy for the sidebar; child order is the user's saved `folderOrder[parent]`, then the rest alphabetically.
- **Selection.** `selectedFolderURL == nil` means "All Songs". `displayedSongs` = songs under the selected folder (recursive), with `songOrder[displayedScopeKey]` applied.
- **Queue vs. library.** `playbackQueue` is a snapshot taken when the user hits play, so browsing elsewhere mid-play doesn't disturb auto-advance. Queue edits keep `currentIndex` on the same song.
- **Startup.** The cached `library.json` is shown immediately, then `rescan()` refreshes it from disk (reusing known metadata, reading tags only for new files) and the folder watcher starts.
- **Artwork** lives outside `MusicPlayer`. `ArtworkView(url:size:)` asks `ArtworkCache` for its own image, so loading a cover redraws only that one view. Each file is read once per launch (in the background) and kept in memory. **Don't put artwork back into `songs`**: every write to a `@Published` array redraws the whole window, and doing that once per cover is what made artwork slow.
- **Edit Order** (in `LibraryView`, driven by `SongReorderController` in `SongReorder.swift`). An "Edit Order" button above the song list turns on drag-to-rearrange. The dragged song is drawn as a floating card; as the pointer enters each row the controller moves it in `liveOrder`, a local copy of the order, so the list rearranges live without touching `MusicPlayer`. On drop, `setSongOrder(_:scopeKey:)` saves it once. **Don't write to `songOrder` per step**: each write redraws the sidebar and the whole list and rewrites UserDefaults. "Reset Order" clears `songOrder` for the folder. The sidebar tree and `songsRecursivelyIn` apply the same `songOrder[folder]`.
- **Playback position** lives in `PlaybackProgress` (`player.progress`), observed only by the seek bar, for the same reason as artwork: it ticks every 0.3 s, and publishing it from `MusicPlayer` would redraw the whole window on each tick.
- **Drag & drop** (in `FolderTreeNodeView`). Dropping a sibling folder reorders it; dropping a song or Finder audio file moves the file on disk (`moveSong`), with " (n)" suffixes on name clashes.
- **Deletes** go to the Trash after a `confirmTrash` prompt, and clean up the queue, selection and saved orders.
- **Welcome guide.** Shown while `hasCompletedOnboarding` is `false`. Finishing or skipping sets it to `true`; Settings → Library → Show Guide (and the empty Library prompt) set it back to `false`. Users who already have a library when the app starts are marked as done, so upgraders never see it.
- **Shuffle** reorders `playbackQueue` itself, so the Queue screen always shows the real play order. The current song moves to the top; the pre-shuffle order lives in `unshuffledQueue` and comes back when shuffle is turned off. Queue edits (`addToQueue`, `moveSong`) keep both lists in step.
- **Repeat.** All: `next()` / `previous()` wrap around the queue. One: only a song *finishing* replays it (`songDidFinish`); the Next / Previous buttons still move through the queue.
- **Now Playing** (`+NowPlaying`). macOS sends media keys, AirPods taps and Control Center controls to the app that last published Now Playing info, so `refreshNowPlaying()` runs on every play / pause / seek / song change / stop. It is not called per progress tick: the system extrapolates the position from the playback rate. Artwork is added once `ArtworkCache` has it.
- **Resume where you left off** (`+Resume`, Settings → Playback toggle, on by default). The queue, current song and position are saved to `playback.json` on song change, pause, stop, quit and every ~10 s while playing (`PlaybackStateStore` skips unchanged writes). At launch, after the cached library is shown, the queue is rebuilt from `songs` (missing files dropped) and the song is loaded **paused** at its position. Turning the toggle off deletes the file.
- **Menu-bar player** (`Features/MenuBar`, Settings → Playback toggle, on by default). A `MenuBarExtra` (`.window` style) built from the same `TransportControls` and `SeekBar` as the player bar. "Open myTunes" brings the main window forward, or reopens it the way a Dock-icon click does. **Don't give the `WindowGroup` an `id`**: macOS saves the window size under a key derived from it (`myTunes.ContentView-1-AppWindow-1`), so changing it resets every user's window size.
- **Update check** (`UpdateChecker` + `UpdateState`). Settings → Updates → Check Now, or myTunes → Check for Updates… (answers with an alert). It GETs `api.github.com/repos/Ashish-More-02/myTunes/releases/latest` (unauthenticated, ephemeral session, no identifiers) and compares `tag_name` with `CFBundleShortVersionString`. Drafts and pre-releases are never returned, so they don't prompt anyone. "Check automatically" is **off by default**; when on, it checks at launch, then whenever 24 h have passed since the last *successful* check (saved in `lastUpdateCheck`; looked at hourly and on wake, because `Task.sleep` doesn't count time the Mac is asleep). A check already in flight is shared (the menu command waits for it), and none runs while an update installs. The found release is kept while a later check runs or fails, so the install UI never disappears. A newer release shows a card in the sidebar (click to install; × hides it until the next version), an **Install and Relaunch** row in Settings, and the same button in the menu alert.
  - **Installing** (`UpdateInstaller`): downloads the release's `*-macOS.zip` asset into a temp folder on the app's disk, unzips it, and refuses it unless the bundle id and `CFBundleShortVersionString` match the release and the code signature is intact (`SecStaticCodeCheckValidity`, strict; `build_app.sh` signs ad-hoc). If the running app is ever signed with a Developer ID, the update must carry the same team id. A detached `/bin/bash` script then waits (up to 60 s) for the app's pid to exit (if it doesn't, it gives up without touching the app), moves the old bundle aside, moves the new one in (restoring the old one if that fails), `open`s it and deletes the temp folder. `URLSession` downloads aren't quarantined, so there's no Gatekeeper prompt.
  - **Fallbacks:** if the app can't replace itself (not writable, or run from a read-only *App Translocation* copy, i.e. opened straight from Downloads), the button reads **Download** and the new app is saved to `~/Downloads/myTunes X.Y.Z/` and shown in Finder; the button then reads **Show in Finder**. A release without a zip asset just opens its page. `UpdateState` is separate from `MusicPlayer` so update checks never redraw the player.
- **Keyboard.** `NSEvent` local monitors (key code 49 = Space, 53 = Esc), skipped while a text field has focus.

### Persisted data (treat as a stable contract)

| Where | Key / file | Contents |
|---|---|---|
| UserDefaults | `colorScheme` | `"dark"` / `"light"` |
| | `darkThemeStyle`, `lightThemeStyle` | `ThemeStyle.rawValue` |
| | `selectedFolderURL` | path, `""` = All Songs |
| | `folderOrder`, `songOrder` | `[String: [String]]` of paths |
| | `defaultVolume` | `Double` 0…1 |
| | `shuffleEnabled` | `Bool` |
| | `repeatMode` | `RepeatMode.rawValue`: `"off"` / `"all"` / `"one"` |
| | `resumePlaybackEnabled` | `Bool`, missing = `true` |
| | `showMenuBarPlayer` | `Bool`, missing = `true` |
| | `hasCompletedOnboarding` | `Bool`, welcome guide finished or skipped |
| | `autoCheckForUpdates` | `Bool`, missing = `false` |
| | `skippedUpdateVersion` | release tag whose sidebar notice was dismissed, e.g. `"v3.1.0"` |
| | `lastUpdateCheck` | `Date` of the last successful update check |
| | `proLicenseKey` | Pro builds only: the entered license key, re-verified at every launch |
| App Support | `myTunes/library.json` | `{ folderURL, songs: [{id, title, artist, album, duration}] }` |
| | `myTunes/playback.json` | `{ queue: [URL], unshuffledQueue: [URL], currentURL, position }` |

Renaming a key or changing a `Codable` shape silently resets users' data. Add new keys to `PreferenceKeys` rather than renaming existing ones.

## Where do I put…?

| Adding… | Put it in |
|---|---|
| A new screen | `Features/<Name>/`, add a case to `NavItem`, a `NavRow` in `SidebarView`, a branch in `ContentView` |
| A new player capability (e.g. shuffle) | A new `Player/MusicPlayer+<Concern>.swift` extension; state goes in `MusicPlayer.swift` |
| File-system / parsing logic | `Services/` (keep it free of SwiftUI and `MusicPlayer`) |
| A view used by 2+ screens | `Components/` |
| A colour, radius or animation | `Theme/Theme.swift` |
| A setting | A `Features/Settings/Sections/` file + a key in `PreferenceKeys` |

**Conventions:** one primary type per file, named after the file; extensions named `Type+Concern.swift`; a `///` doc comment on every type; `// MARK: -` to group sections in longer files; keep files under ~200 lines, and split by concern when one grows past that.

## Brand palette (`Theme/Theme.swift`)

- Navy `rgb(26, 50, 99)`
- Slate `rgb(84, 119, 146)`
- Amber `rgb(250, 185, 91)`: accent (dark)
- Coffee `rgb(78, 52, 36)`: accent (light)
- Cream `rgb(232, 226, 219)`

## Open ideas

- **Unit tests** — add a `myTunesTests` target covering `LibraryScanner`, `URLOrderStore`, `FileManager+Library` and the queue/ordering logic (needs full Xcode for XCTest).
- **Gapless playback**: replace the per-song `AVAudioPlayer` with `AVQueuePlayer` or `AVAudioEngine`.
- **Recently played** virtual folder.
