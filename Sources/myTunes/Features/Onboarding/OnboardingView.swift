import SwiftUI
import UniformTypeIdentifiers

/// The first-run welcome guide. While it is showing it fills the whole window
/// in place of the sidebar, library and player bar.
///
/// Walks a new user through: what myTunes is → choosing a music folder →
/// how the app works → done. Every step can be skipped; the user can pick a
/// folder later from the sidebar or Settings, and replay this guide from
/// Settings → Library.
struct OnboardingView: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    /// Called when the user finishes or skips the guide.
    let onFinish: () -> Void

    @State private var step: Step = .welcome
    /// Direction of the last step change, so the slide transition runs the right way.
    @State private var goingForward = true

    enum Step: Int, CaseIterable {
        case welcome, library, tour, ready
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            stepContent
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: goingForward ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: goingForward ? .leading : .trailing).combined(with: .opacity)
                ))
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            bottomBar
                .frame(maxWidth: 820)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            // The welcome step already shows the big logo.
            if step != .welcome {
                AppLogo {
                    Image(systemName: "music.note.list")
                        .font(.title2)
                        .foregroundColor(Theme.accent(scheme))
                }
                .frame(width: 30, height: 30)
                .squircleClip(radius: Theme.R.sm)
                Text("myTunes")
                    .font(.headline)
                    .foregroundColor(Theme.text(scheme))
            }
            Spacer()
            if step != .ready {
                Button("Skip setup") { onFinish() }
                    .buttonStyle(CapsulePillButtonStyle(variant: .tinted, scheme: scheme))
                    .help("Close the guide. You can choose a folder later from the sidebar or Settings.")
            }
        }
        .frame(height: 32)
        .padding(.horizontal, 28)
        .padding(.top, 24)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .welcome: WelcomeStep(scheme: scheme)
        case .library: LibraryStep(player: player, scheme: scheme)
        case .tour: TourStep(scheme: scheme)
        case .ready: ReadyStep(player: player, scheme: scheme)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            pageDots
            Spacer()
            if step != .welcome {
                Button("Back") { go(to: step.rawValue - 1) }
                    .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
            }
            Button(primaryLabel) { primaryAction() }
                .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
                .keyboardShortcut(.defaultAction)
                .disabled(step == .library && player.isLoading)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 32)
        .padding(.top, 8)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(Step.allCases, id: \.self) { s in
                Capsule()
                    .fill(s == step ? Theme.accent(scheme) : Theme.secondaryText(scheme).opacity(0.35))
                    .frame(width: s == step ? 22 : 8, height: 8)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: step)
        .accessibilityElement()
        .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
    }

    private var primaryLabel: String {
        switch step {
        case .welcome: return "Get Started"
        case .library: return player.folderURL == nil ? "Set Up Later" : "Continue"
        case .tour: return "Continue"
        case .ready: return "Start Listening"
        }
    }

    private func primaryAction() {
        if step == .ready {
            onFinish()
        } else {
            go(to: step.rawValue + 1)
        }
    }

    private func go(to index: Int) {
        guard let next = Step(rawValue: index) else { return }
        goingForward = index > step.rawValue
        withAnimation(.easeInOut(duration: 0.28)) { step = next }
    }
}

// MARK: - Shared pieces

/// Big icon + title + body text used at the top of each step.
/// `hero` makes everything larger, for the closing "You're all set" step.
private struct StepHeader: View {
    let icon: String
    let title: String
    let message: String
    var hero: Bool = false
    let scheme: ColorScheme

    var body: some View {
        VStack(spacing: hero ? 18 : 14) {
            LineIcon(systemName: icon, size: hero ? 70 : 48, weight: .light)
                .foregroundColor(hero ? Theme.accent(scheme) : Theme.text(scheme))
                .padding(.bottom, hero ? 8 : 0)
            Text(title)
                .font(.system(size: hero ? 42 : 31, weight: .bold))
                .foregroundColor(Theme.text(scheme))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.system(size: hero ? 18 : 16))
                .lineSpacing(3)
                .foregroundColor(Theme.secondaryText(scheme))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: hero ? 600 : 560)
        }
    }
}

// MARK: - Step 1: Welcome

private struct WelcomeStep: View {
    let scheme: ColorScheme

    var body: some View {
        VStack(spacing: 28) {
            AppLogo {
                IconBadge(systemName: "music.note", color: Theme.musicPink, size: 116)
            }
            .frame(width: 116, height: 116)
            .squircleClip(radius: 26)
            .shadow(color: .black.opacity(0.25), radius: 14, y: 7)

            VStack(spacing: 12) {
                Text("Welcome to myTunes")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text("A simple, offline player for the music files you already own.\nLet's get you set up. It only takes a minute.")
                    .font(.system(size: 16))
                    .lineSpacing(3)
                    .foregroundColor(Theme.secondaryText(scheme))
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 16) {
                highlight(icon: "folder",
                          title: "Your folders", text: "Plays music straight from folders on your Mac")
                highlight(icon: "lock",
                          title: "Private", text: "No account, no network, no tracking")
                highlight(icon: "hifispeaker",
                          title: "Lossless", text: "Plays every file at its original quality")
            }
        }
        .padding(.horizontal, 40)
    }

    private func highlight(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 9) {
            LineIcon(systemName: icon, size: 25)
                .foregroundColor(Theme.text(scheme))
            Text(title)
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundColor(Theme.text(scheme))
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText(scheme))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(width: 205, height: 150, alignment: .top)
        .squircle(Theme.hover(scheme), radius: Theme.R.lg)
    }
}

// MARK: - Step 2: Choose a music folder

private struct LibraryStep: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @State private var isDropTargeted = false

    var body: some View {
        VStack(spacing: 24) {
            StepHeader(
                icon: "folder.badge.plus",
                title: "Choose your music folder",
                message: "Pick the folder where you keep your music. myTunes scans it and every subfolder, then watches it for new songs. Your files are never copied or uploaded.",
                scheme: scheme
            )

            folderBox

            Text("Supports MP3, M4A, AAC, WAV, AIFF and FLAC")
                .font(.system(size: 13))
                .foregroundColor(Theme.secondaryText(scheme))
        }
        .padding(.horizontal, 48)
    }

    private var folderBox: some View {
        Group {
            if player.isLoading {
                scanning
            } else if let url = player.folderURL {
                chosen(url)
            } else {
                empty
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 135)
        .squircle(isDropTargeted ? Theme.accent(scheme).opacity(0.12) : Theme.hover(scheme), radius: Theme.R.xl)
        .overlay(
            Squircle(radius: Theme.R.xl)
                .strokeBorder(
                    isDropTargeted ? Theme.accent(scheme) : Theme.secondaryText(scheme).opacity(0.35),
                    style: StrokeStyle(lineWidth: 1.5, dash: player.folderURL == nil ? [6, 5] : [])
                )
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted, perform: handleDrop)
        .animation(.easeInOut(duration: 0.15), value: isDropTargeted)
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Button {
                player.pickFolder()
            } label: {
                Label("Choose Music Folder…", systemImage: "folder")
            }
            .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
            Text("or drag a folder here from Finder")
                .font(.system(size: 14))
                .foregroundColor(Theme.secondaryText(scheme))
        }
    }

    private var scanning: some View {
        VStack(spacing: 12) {
            ProgressView().controlSize(.regular)
            Text("Scanning \(player.folderURL?.lastPathComponent ?? "folder")…")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.text(scheme))
        }
    }

    private func chosen(_ url: URL) -> some View {
        HStack(spacing: 16) {
            LineIcon(systemName: "checkmark.circle", size: 33, weight: .light)
                .foregroundColor(Theme.text(scheme))
            VStack(alignment: .leading, spacing: 5) {
                Text(url.lastPathComponent)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.text(scheme))
                Text(url.path)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(summary)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Theme.accent(scheme))
            }
            Spacer(minLength: 12)
            Button("Change…") { player.pickFolder() }
                .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
        }
        .padding(.horizontal, 22)
    }

    private var summary: String {
        let songs = player.songs.count
        let folders = player.folders.count
        if songs == 0 { return "No songs found yet. You can add some later." }
        let s = songs == 1 ? "1 song" : "\(songs) songs"
        let f = folders == 1 ? "1 folder" : "\(folders) folders"
        return folders > 0 ? "\(s) in \(f)" : s
    }

    /// Accepts a single folder dragged in from Finder.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let url else { return }
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else { return }
            Task { @MainActor in await player.loadFolder(url) }
        }
        return true
    }
}

// MARK: - Step 3: How it works

private struct TourStep: View {
    let scheme: ColorScheme

    private struct Tip: Identifiable {
        let icon: String
        let title: String
        let text: String
        var id: String { title }
    }

    private let tips: [Tip] = [
        Tip(icon: "sidebar.left", title: "Browse by folder",
            text: "Your folder tree lives in the sidebar. Click a folder to see its songs."),
        Tip(icon: "play", title: "Click to play",
            text: "Click a song to play it. myTunes carries on through the rest of the list."),
        Tip(icon: "music.note.list", title: "Build a queue",
            text: "Right-click any song and choose Add to Queue to line it up."),
        Tip(icon: "hand.draw", title: "Drag & drop",
            text: "Drag songs between folders to move the files, or drop files in from Finder."),
        Tip(icon: "folder.badge.plus", title: "Playlists are folders",
            text: "Want a playlist? Create a subfolder (+ in the sidebar) and drag songs into it."),
        Tip(icon: "gearshape", title: "Make it yours",
            text: "Pick a theme, rescan your library or replay this guide in Settings.")
    ]

    var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 9) {
                Text("How myTunes works")
                    .font(.system(size: 31, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text("A few things worth knowing before you dive in.")
                    .font(.system(size: 16))
                    .foregroundColor(Theme.secondaryText(scheme))
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 15), GridItem(.flexible())], spacing: 15) {
                ForEach(tips) { tip in
                    HStack(alignment: .top, spacing: 13) {
                        LineIcon(systemName: tip.icon, size: 20)
                            .foregroundColor(Theme.text(scheme))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tip.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Theme.text(scheme))
                            Text(tip.text)
                                .font(.system(size: 13))
                                .foregroundColor(Theme.secondaryText(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                    .squircle(Theme.hover(scheme), radius: Theme.R.lg)
                }
            }
        }
        .padding(.horizontal, 44)
    }
}

// MARK: - Step 4: Ready

private struct ReadyStep: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    var body: some View {
        StepHeader(
            icon: player.folderURL == nil ? "hand.wave" : "checkmark.seal",
            title: "You're all set",
            message: message,
            hero: true,
            scheme: scheme
        )
        .padding(.horizontal, 48)
    }

    private var message: String {
        if player.folderURL == nil {
            return "Whenever you're ready, choose a music folder with Choose Folder in the sidebar, or in Settings → Library."
        }
        let n = player.songs.count
        if n == 0 {
            return "Your folder is connected. Add audio files to it, or drop them onto a folder in the sidebar, and they'll show up automatically."
        }
        return "\(n == 1 ? "1 song is" : "\(n) songs are") ready to play. Enjoy your music!"
    }
}
