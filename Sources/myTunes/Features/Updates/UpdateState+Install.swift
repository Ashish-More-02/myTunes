import AppKit

/// "Install and Relaunch": download the release zip, check it, swap it in for the
/// running app and reopen. When the app can't replace itself (no write access, or
/// run from a read-only translocated copy), the new app is saved to Downloads and
/// shown in Finder instead. Releases without a zip just open the release page.
extension UpdateState {
    /// What the install button does for this release.
    enum InstallMode {
        case replaceAndRelaunch
        case saveToDownloads
        case openReleasePage
    }

    /// Cached per release (see `cachedInstallMode`); `install(_:)` re-checks for real.
    func installMode(for release: ReleaseInfo) -> InstallMode {
        if let cached = cachedInstallMode, cached.tag == release.tag { return cached.mode }
        return refreshInstallMode(for: release)
    }

    @discardableResult
    private func refreshInstallMode(for release: ReleaseInfo) -> InstallMode {
        let mode: InstallMode
        if release.downloadURL == nil {
            mode = .openReleasePage
        } else {
            mode = UpdateInstaller.canReplaceRunningApp ? .replaceAndRelaunch : .saveToDownloads
        }
        cachedInstallMode = (release.tag, mode)
        return mode
    }

    /// The label of the main button for this release, matching `performPrimaryAction`.
    func installButtonTitle(for release: ReleaseInfo) -> String {
        if savedAppURL != nil { return "Show in Finder" }
        switch installMode(for: release) {
        case .replaceAndRelaunch: return "Install and Relaunch"
        case .saveToDownloads: return "Download"
        case .openReleasePage: return "View on GitHub"
        }
    }

    /// The app saved to Downloads by the last install, if it's still there.
    var savedAppURL: URL? {
        guard case .savedToDownloads(let url) = installPhase,
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    /// The main button / sidebar card: shows the saved app in Finder if the update
    /// was already downloaded, otherwise installs.
    func performPrimaryAction(_ release: ReleaseInfo, alertOnFailure: Bool = false) {
        if let saved = savedAppURL {
            NSWorkspace.shared.activateFileViewerSelecting([saved])
        } else {
            install(release, alertOnFailure: alertOnFailure)
        }
    }

    /// Runs the whole install. With `alertOnFailure`, errors also show an alert
    /// (used from the app menu, where Settings may not be visible).
    func install(_ release: ReleaseInfo, alertOnFailure: Bool = false) {
        guard !installPhase.isBusy else { return }
        // Re-check rather than trust the cache: the app may have been moved since.
        let mode = refreshInstallMode(for: release)
        if mode == .openReleasePage {
            openReleasePage(release)
            return
        }

        installPhase = .downloading(0)
        Task {
            do {
                let staged = try await UpdateInstaller.stage(release) { fraction in
                    Task { @MainActor [weak self] in
                        // Tasks may land out of order: only ever move forward.
                        guard let self, case .downloading(let shown) = self.installPhase, fraction > shown else { return }
                        self.installPhase = .downloading(fraction)
                    }
                }
                installPhase = .installing
                switch mode {
                case .replaceAndRelaunch:
                    try UpdateInstaller.replaceAndRelaunch(with: staged)
                    NSApp.terminate(nil)
                    // Still here: quitting was cancelled or deferred. The helper gives up
                    // (without touching the app) once its wait runs out; if we're still
                    // running by then, say so.
                    try? await Task.sleep(nanoseconds: (UpdateInstaller.helperWaitSeconds + 5) * 1_000_000_000)
                    throw UpdateInstaller.InstallError.didNotQuit
                case .saveToDownloads:
                    let app = try UpdateInstaller.saveToDownloads(staged, release: release)
                    installPhase = .savedToDownloads(app)
                    NSWorkspace.shared.activateFileViewerSelecting([app])
                case .openReleasePage:
                    break
                }
            } catch {
                let message = Self.message(for: error)
                installPhase = .failed(message)
                if alertOnFailure { Self.showInstallFailedAlert(message, release: release) }
            }
        }
    }

    private static func showInstallFailedAlert(_ message: String, release: ReleaseInfo) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Couldn't install the update"
        alert.informativeText = "\(message)\n\nYou can download it from GitHub instead."
        alert.addButton(withTitle: "Open GitHub")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(release.pageURL)
        }
    }
}
