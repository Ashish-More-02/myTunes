import AppKit

/// Whether a newer myTunes is on GitHub. Owned by `MyTunesApp`, next to the
/// `MusicPlayer` (kept separate so update checks never redraw the player).
///
/// Checking is manual by default (Settings → Updates → Check Now, or
/// myTunes → Check for Updates…). With "Check automatically" on, it checks at
/// launch, then whenever a day has passed since the last successful check (looked
/// at hourly and on wake, so a sleeping laptop doesn't skip days). Installing lives
/// in `UpdateState+Install.swift`.
@MainActor
final class UpdateState: ObservableObject {
    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available(ReleaseInfo)
        case failed(String)
    }

    /// Progress of "Install and Relaunch" (see `UpdateState+Install.swift`).
    enum InstallPhase: Equatable {
        case idle
        case downloading(Double)
        case installing
        /// Couldn't replace the app in place, so the new one was saved here.
        case savedToDownloads(URL)
        case failed(String)

        var isBusy: Bool {
            switch self {
            case .downloading, .installing: return true
            default: return false
            }
        }
    }

    /// The result of the latest check, or `.checking` while one runs.
    @Published private(set) var status: Status = .idle

    /// The newer release found by the last successful check. Unlike `status`, it is
    /// kept while a later check runs or fails, so the install UI never blinks out.
    @Published private(set) var availableRelease: ReleaseInfo? {
        didSet {
            guard availableRelease?.tag != oldValue?.tag else { return }
            // A different release: forget the old one's "failed" / "saved" state.
            installPhase = .idle
            cachedInstallMode = nil
        }
    }

    /// Set only by `install(_:)` in `UpdateState+Install.swift` (internal so that file can write it).
    @Published var installPhase: InstallPhase = .idle

    /// When the last *successful* check finished. Saved, so "once a day" survives relaunches.
    @Published private(set) var lastChecked: Date?

    /// Saved in `PreferenceKeys.autoCheckForUpdates`. Default `false`: the app stays
    /// fully offline unless the user turns this on or checks by hand.
    @Published var autoCheckEnabled: Bool {
        didSet {
            guard oldValue != autoCheckEnabled else { return }
            UserDefaults.standard.set(autoCheckEnabled, forKey: PreferenceKeys.autoCheckForUpdates)
            autoCheckEnabled ? startAutoChecks() : stopAutoChecks()
        }
    }

    /// The release tag the user dismissed in the sidebar (`PreferenceKeys.skippedUpdateVersion`).
    /// Settings still shows it; only the sidebar pill hides until a newer one comes out.
    @Published private(set) var skippedTag: String?

    let currentVersion = AppVersion.current

    /// The check in flight, so a second caller waits for it instead of getting `.checking`.
    private var checkTask: Task<Status, Never>?
    private var autoCheckTask: Task<Void, Never>?
    private var wakeObserver: NSObjectProtocol?
    /// `installMode(for:)` touches the file system, and view bodies ask for it on
    /// every redraw (≈100 times during a download), so it's worked out once per release.
    var cachedInstallMode: (tag: String, mode: InstallMode)?

    private static let checkInterval: TimeInterval = 24 * 60 * 60
    /// How often the auto-check loop looks at whether a day has passed.
    private static let pollInterval: UInt64 = 60 * 60 * 1_000_000_000

    init() {
        let defaults = UserDefaults.standard
        autoCheckEnabled = defaults.bool(forKey: PreferenceKeys.autoCheckForUpdates)
        skippedTag = defaults.string(forKey: PreferenceKeys.skippedUpdateVersion)
        lastChecked = defaults.object(forKey: PreferenceKeys.lastUpdateCheck) as? Date
        if autoCheckEnabled { startAutoChecks() }
    }

    // MARK: - Reading

    /// Show the sidebar pill: an update exists and the user hasn't dismissed this version.
    var showsSidebarNotice: Bool {
        guard let release = availableRelease else { return false }
        return release.tag != skippedTag
    }

    // MARK: - Actions

    /// Checks GitHub now and returns the new status (also published). If a check is
    /// already running, waits for that one. Skipped while an update is installing.
    @discardableResult
    func checkNow() async -> Status {
        if installPhase.isBusy { return status }
        if let running = checkTask { return await running.value }
        // Its own task, not a child of the caller: turning auto-check off cancels
        // the polling loop but lets a request that's already out finish normally.
        let task = Task { await performCheck() }
        checkTask = task
        let result = await task.value
        checkTask = nil
        return result
    }

    private func performCheck() async -> Status {
        let previous = status
        status = .checking
        do {
            let release = try await UpdateChecker.fetchLatestRelease()
            // Unknown local version (e.g. `swift run`): never claim an update.
            let isNewer = currentVersion.map { release.version > $0 } ?? false
            // Don't swap the release out from under an install that started meanwhile.
            if !installPhase.isBusy { availableRelease = isNewer ? release : nil }
            status = isNewer ? .available(release) : .upToDate
            let now = Date()
            lastChecked = now
            UserDefaults.standard.set(now, forKey: PreferenceKeys.lastUpdateCheck)
        } catch let error as URLError where error.code == .cancelled {
            status = previous
        } catch is CancellationError {
            status = previous
        } catch {
            status = .failed(Self.message(for: error))
        }
        return status
    }

    /// For the app menu: checks, then reports the result in an alert, as Mac apps do.
    func checkFromMenu() {
        Task {
            if installPhase.isBusy {
                Self.showAlert("An update is already being installed",
                               "Its progress is shown in the sidebar and in Settings → Updates.")
                return
            }
            showResultAlert(await checkNow())
        }
    }

    /// Hides the sidebar pill for this release.
    func skip(_ release: ReleaseInfo) {
        skippedTag = release.tag
        UserDefaults.standard.set(release.tag, forKey: PreferenceKeys.skippedUpdateVersion)
    }

    func openReleasePage(_ release: ReleaseInfo? = nil) {
        NSWorkspace.shared.open(release?.pageURL ?? UpdateChecker.releasesPageURL)
    }

    // MARK: - Automatic checks

    private func startAutoChecks() {
        stopAutoChecks()
        autoCheckTask = Task { [weak self] in
            await self?.checkNow()  // at launch, or right after switching it on
            while !Task.isCancelled {
                // `Task.sleep` doesn't count time the Mac is asleep, so this only
                // decides when to *look*; `checkIfDue` compares real dates.
                try? await Task.sleep(nanoseconds: Self.pollInterval)
                await self?.checkIfDue()
            }
        }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in await self?.checkIfDue() }
        }
    }

    private func stopAutoChecks() {
        autoCheckTask?.cancel()
        autoCheckTask = nil
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        wakeObserver = nil
    }

    /// Checks if auto-check is on and a day has passed since the last successful check.
    /// Failed checks don't count, so being offline retries on the next poll.
    private func checkIfDue() async {
        guard autoCheckEnabled, !Task.isCancelled else { return }
        if let last = lastChecked, Date().timeIntervalSince(last) < Self.checkInterval { return }
        await checkNow()
    }

    // MARK: - Helpers

    static func message(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "You're offline."
            case .timedOut:
                return "GitHub didn't respond in time."
            default:
                break
            }
        }
        return error.localizedDescription
    }

    private func showResultAlert(_ status: Status) {
        let currentText = currentVersion.map { "You have version \($0)." }
        switch status {
        case .available(let release):
            let alert = NSAlert()
            alert.messageText = "myTunes \(release.version) is available"
            alert.informativeText = [currentText, release.title].compactMap { $0 }.joined(separator: "\n\n")
            alert.addButton(withTitle: installButtonTitle(for: release))
            alert.addButton(withTitle: "Later")
            alert.addButton(withTitle: "Release Notes")
            NSApp.activate(ignoringOtherApps: true)
            switch alert.runModal() {
            case .alertFirstButtonReturn: performPrimaryAction(release, alertOnFailure: true)
            case .alertThirdButtonReturn: openReleasePage(release)
            default: break
            }
        case .upToDate:
            if let currentText {
                Self.showAlert("You're up to date", "\(currentText) It's the newest release.")
            } else {
                Self.showAlert("Development build", "This build has no version number, so updates aren't offered.")
            }
        case .failed(let message):
            Self.showAlert("Couldn't check for updates", message, style: .warning)
        case .idle, .checking:
            break
        }
    }

    static func showAlert(_ title: String, _ message: String, style: NSAlert.Style = .informational) {
        let alert = NSAlert()
        alert.alertStyle = style
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
