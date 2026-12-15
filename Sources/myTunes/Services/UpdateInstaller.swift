import Foundation
import Security

/// Downloads a release's zip, unpacks and checks the new `myTunes.app`, and either
/// swaps it in for the running app and relaunches, or saves it to Downloads.
///
/// Swapping happens in a small shell script started just before the app quits:
/// it waits for this process to exit, moves the old bundle aside, moves the new
/// one into its place, opens it, and deletes the old one. If the move fails, the
/// old bundle is put back, so a failed update never leaves the user without an app.
/// If the app doesn't quit in time, the script gives up without touching anything.
///
/// Before that, the new bundle must have the same bundle id, the release's version,
/// and an intact code signature (`build_app.sh` signs every build). If the running
/// app is signed by a developer team, the update must be signed by the same team.
///
/// Files downloaded by `URLSession` don't get the quarantine flag that browsers
/// add, so the new build opens without the Gatekeeper "right-click → Open" step.
enum UpdateInstaller {
    enum InstallError: LocalizedError {
        case noDownload
        case badResponse(Int)
        case unzipFailed
        case appNotFound
        case wrongApp(String)
        case badSignature(String)
        case didNotQuit

        var errorDescription: String? {
            switch self {
            case .noDownload: return "This release has no zip to download."
            case .badResponse(let code): return "The download failed (\(code))."
            case .unzipFailed: return "Couldn't unzip the download."
            case .appNotFound: return "The download didn't contain myTunes.app."
            case .wrongApp(let detail): return "The downloaded app doesn't match this release (\(detail))."
            case .badSignature(let detail): return "The downloaded app's signature isn't valid (\(detail))."
            case .didNotQuit: return "myTunes didn't quit, so the update wasn't installed."
            }
        }
    }

    /// A downloaded, unzipped and checked `myTunes.app`, waiting in a staging folder.
    struct StagedUpdate {
        let appURL: URL
        /// Temporary folder holding the zip and the unpacked app; deleted after installing.
        let stagingDirectory: URL
    }

    // MARK: - Where the app lives

    /// The running app bundle, or `nil` when not running from a `.app` (e.g. `swift run`).
    static var runningAppURL: URL? {
        let url = Bundle.main.bundleURL
        return url.pathExtension == "app" ? url : nil
    }

    /// `true` if the running app can be replaced where it is. `false` when not run
    /// from a `.app`, when macOS runs it from a read-only "translocated" copy (an
    /// unsigned app opened straight from Downloads), or without write permission.
    static var canReplaceRunningApp: Bool {
        guard let app = runningAppURL, !app.path.contains("/AppTranslocation/") else { return false }
        let fm = FileManager.default
        return fm.isWritableFile(atPath: app.deletingLastPathComponent().path)
            && fm.isWritableFile(atPath: app.path)
    }

    // MARK: - Download and unpack

    /// Downloads the release zip, unzips it and checks that it holds myTunes at the
    /// release's version. `progress` gets 0…1 (on a background queue).
    static func stage(_ release: ReleaseInfo, progress: @escaping @Sendable (Double) -> Void) async throws -> StagedUpdate {
        guard let downloadURL = release.downloadURL else { throw InstallError.noDownload }

        let staging = try makeStagingDirectory()
        do {
            let zip = staging.appendingPathComponent("update.zip")
            try await download(downloadURL, to: zip, expectedSize: release.downloadSize, progress: progress)

            let unpacked = staging.appendingPathComponent("unpacked", isDirectory: true)
            try await run("/usr/bin/ditto", ["-x", "-k", zip.path, unpacked.path], error: .unzipFailed)
            try? FileManager.default.removeItem(at: zip)

            guard let app = findApp(in: unpacked) else { throw InstallError.appNotFound }
            try verify(app, release: release)
            // Belt and braces: make sure nothing marked it as quarantined.
            try? await run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", app.path], error: .unzipFailed)
            return StagedUpdate(appURL: app, stagingDirectory: staging)
        } catch {
            try? FileManager.default.removeItem(at: staging)
            throw error
        }
    }

    // MARK: - Install

    /// How long the helper waits for the app to quit before giving up.
    static let helperWaitSeconds: UInt64 = 60

    /// Starts the helper that replaces the running app with `update` once this
    /// process exits, then reopens it. Call `NSApp.terminate` right after.
    static func replaceAndRelaunch(with update: StagedUpdate) throws {
        guard let destination = runningAppURL else { throw InstallError.appNotFound }
        let script = update.stagingDirectory.appendingPathComponent("install.sh")
        try installScript.write(to: script, atomically: true, encoding: .utf8)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [
            script.path,
            String(ProcessInfo.processInfo.processIdentifier),
            String(helperWaitSeconds * 10),
            update.appURL.path,
            destination.path,
            update.stagingDirectory.path
        ]
        // Detach from our stdio so the helper outlives the app cleanly.
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    /// Fallback when the app can't replace itself: moves the new app into
    /// `~/Downloads` and returns where it went, for revealing in Finder.
    static func saveToDownloads(_ update: StagedUpdate, release: ReleaseInfo) throws -> URL {
        let fm = FileManager.default
        let downloads = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
        // A folder, so no extension: "myTunes 3.1.0" → "myTunes 3.1.0 (1)", not "myTunes 3.1 (1).0".
        let folder = fm.uniqueDestination(in: downloads, filename: "myTunes \(release.version)", splittingExtension: false)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent("myTunes.app")
        try fm.moveItem(at: update.appURL, to: destination)
        try? fm.removeItem(at: update.stagingDirectory)
        return destination
    }

    /// Arguments: pid, wait ticks (0.1 s each), new app, destination, staging folder.
    private static let installScript = """
    #!/bin/bash
    set -u
    PID="$1"; TICKS="$2"; NEW="$3"; DEST="$4"; STAGE="$5"
    # Wait for the old app to quit. If it never does (quitting was cancelled),
    # give up: replacing a running app and reopening would only bring the old one forward.
    i=0
    while kill -0 "$PID" 2>/dev/null; do
        i=$((i + 1))
        if [ "$i" -gt "$TICKS" ]; then rm -rf "$STAGE"; exit 1; fi
        sleep 0.1
    done
    BACKUP="$STAGE/previous.app"
    if mv "$DEST" "$BACKUP"; then
        if mv "$NEW" "$DEST"; then
            rm -rf "$BACKUP"
        else
            mv "$BACKUP" "$DEST"
        fi
    fi
    open "$DEST"
    rm -rf "$STAGE"
    """

    // MARK: - Helpers

    /// A temporary folder on the same disk as the app, so the final move is a quick rename.
    private static func makeStagingDirectory() throws -> URL {
        let fm = FileManager.default
        if let app = runningAppURL,
           let dir = try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                 appropriateFor: app, create: true) {
            return dir
        }
        let dir = fm.temporaryDirectory.appendingPathComponent("myTunes-update-\(UUID().uuidString)")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// `myTunes.app` at the top of the zip, or one folder down.
    private static func findApp(in folder: URL) -> URL? {
        let fm = FileManager.default
        let top = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        if let app = top.first(where: { $0.pathExtension == "app" }) { return app }
        for sub in top where fm.isExistingDirectory(sub) {
            let inner = (try? fm.contentsOfDirectory(at: sub, includingPropertiesForKeys: nil)) ?? []
            if let app = inner.first(where: { $0.pathExtension == "app" }) { return app }
        }
        return nil
    }

    /// The new bundle must be myTunes (same bundle id) at the release's version, with
    /// an intact signature (and the running app's team, if it has one).
    private static func verify(_ app: URL, release: ReleaseInfo) throws {
        try verifySignature(app)
        guard let info = Bundle(url: app)?.infoDictionary else { throw InstallError.appNotFound }
        let id = info["CFBundleIdentifier"] as? String
        if let expected = Bundle.main.bundleIdentifier, id != expected {
            throw InstallError.wrongApp("bundle id \(id ?? "missing")")
        }
        let version = (info["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init)
        guard version == release.version else {
            throw InstallError.wrongApp("version \(version?.description ?? "missing"), expected \(release.version)")
        }
    }

    private static func verifySignature(_ app: URL) throws {
        var newCode: SecStaticCode?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &newCode) == errSecSuccess, let newCode else {
            throw InstallError.badSignature("unreadable")
        }
        // Every file in the bundle must match what was signed.
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        let status = SecStaticCodeCheckValidity(newCode, flags, nil)
        guard status == errSecSuccess else {
            let reason = SecCopyErrorMessageString(status, nil) as String? ?? "error \(status)"
            throw InstallError.badSignature(reason)
        }
        // Ad-hoc builds have no team; once releases are signed with a Developer ID,
        // only updates from that same team are accepted.
        if let runningApp = runningAppURL, let team = teamIdentifier(of: runningApp),
           teamIdentifier(of: app) != team {
            throw InstallError.badSignature("signed by a different developer")
        }
    }

    private static func teamIdentifier(of app: URL) -> String? {
        var code: SecStaticCode?
        var info: CFDictionary?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess
        else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }

    private static func run(_ tool: String, _ arguments: [String], error: InstallError) async throws {
        try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = arguments
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus != 0 { throw error }
        }.value
    }

    private static func download(_ url: URL, to destination: URL, expectedSize: Int64?,
                                 progress: @escaping @Sendable (Double) -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let delegate = DownloadDelegate(destination: destination, expectedSize: expectedSize,
                                            progress: progress, continuation: continuation)
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 60
            let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
            session.downloadTask(with: url).resume()
            // The session holds the delegate until the task ends; then let both go.
            session.finishTasksAndInvalidate()
        }
    }
}

/// Reports download progress and moves the finished file into place.
private final class DownloadDelegate: NSObject, URLSessionDownloadDelegate {
    private let destination: URL
    private let expectedSize: Int64?
    private let progress: @Sendable (Double) -> Void
    private var continuation: CheckedContinuation<Void, Error>?
    private var moveError: Error?
    private var lastReported = -1

    init(destination: URL, expectedSize: Int64?, progress: @escaping @Sendable (Double) -> Void,
         continuation: CheckedContinuation<Void, Error>) {
        self.destination = destination
        self.expectedSize = expectedSize
        self.progress = progress
        self.continuation = continuation
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        let total = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : (expectedSize ?? 0)
        guard total > 0 else { return }
        // Report whole percents only, so the UI isn't flooded.
        let percent = Int(Double(totalBytesWritten) / Double(total) * 100)
        if percent != lastReported {
            lastReported = percent
            progress(min(Double(percent) / 100, 1))
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        // `location` is deleted when this returns, so move it now.
        if let http = downloadTask.response as? HTTPURLResponse, http.statusCode != 200 {
            moveError = UpdateInstaller.InstallError.badResponse(http.statusCode)
            return
        }
        do {
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: location, to: destination)
        } catch {
            moveError = error
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error ?? moveError {
            continuation?.resume(throwing: error)
        } else {
            continuation?.resume()
        }
        continuation = nil
    }
}
