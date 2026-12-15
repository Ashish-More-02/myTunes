import SwiftUI

/// Settings → Updates: the current version, a manual "Check Now", the newer
/// release if there is one, and the opt-in "Check automatically" switch.
struct UpdatesSettingsSection: View {
    @ObservedObject var updates: UpdateState
    let scheme: ColorScheme

    var body: some View {
        SettingsGroup("Updates", scheme: scheme) {
            SettingsRow(icon: "arrow.triangle.2.circlepath", color: .blue,
                        title: statusTitle,
                        subtitle: statusSubtitle,
                        scheme: scheme) {
                if updates.status == .checking {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Check Now") { Task { await updates.checkNow() } }
                        .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                        .fixedSize()
                        // A check mid-install could swap the release being installed.
                        .disabled(updates.installPhase.isBusy)
                }
            }

            if let release = updates.availableRelease {
                SettingsDivider(scheme: scheme)
                SettingsRow(icon: "arrow.down.circle.fill", color: .green,
                            title: "myTunes \(release.version.description) is available",
                            subtitle: installSubtitle(release),
                            scheme: scheme) {
                    installControl(release)
                }
            }

            SettingsDivider(scheme: scheme)
            SettingsRow(icon: "clock.badge.checkmark.fill", color: .gray,
                        title: "Check automatically",
                        subtitle: "At launch and once a day. Asks GitHub for the latest version number; sends nothing about you or your music",
                        scheme: scheme) {
                Toggle("", isOn: $updates.autoCheckEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

    // MARK: - Install

    @ViewBuilder
    private func installControl(_ release: ReleaseInfo) -> some View {
        switch updates.installPhase {
        case .downloading(let fraction):
            HStack(spacing: 10) {
                ProgressView(value: fraction)
                    .tint(Theme.accent(scheme))
                    .frame(width: 140)
                Text("\(Int(fraction * 100))%")
                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                    .foregroundColor(Theme.secondaryText(scheme))
                    .frame(width: 38, alignment: .trailing)
            }
        case .installing:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Installing…")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.secondaryText(scheme))
            }
            .fixedSize()
        default:
            HStack(spacing: 10) {
                Button("Release Notes") { updates.openReleasePage(release) }
                    .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
                Button(updates.installButtonTitle(for: release)) { updates.performPrimaryAction(release) }
                    .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
            }
            // The row's text has layout priority; without this a long release
            // title squeezes the buttons until their labels wrap letter by letter.
            .fixedSize()
        }
    }

    private func installSubtitle(_ release: ReleaseInfo) -> String {
        switch updates.installPhase {
        case .failed(let message):
            return "Couldn't install: \(message)"
        case .savedToDownloads:
            return "Saved to Downloads. Drag myTunes into Applications, replacing the old one, to finish"
        case .downloading:
            return "Downloading…"
        case .installing:
            return "myTunes will quit and reopen"
        case .idle:
            switch updates.installMode(for: release) {
            case .replaceAndRelaunch: return "\(release.title). myTunes will quit and reopen with the new version"
            case .saveToDownloads: return "\(release.title). Move myTunes to Applications to update with one click"
            case .openReleasePage: return release.title
            }
        }
    }

    // MARK: - Status

    private var statusTitle: String {
        switch updates.status {
        case .idle: return "Check for updates"
        case .checking: return "Checking…"
        case .upToDate: return "You're up to date"
        case .available: return "Update available"
        case .failed: return "Couldn't check for updates"
        }
    }

    private var statusSubtitle: String {
        let version = updates.currentVersion.map { "Version \($0)" } ?? "Development build"
        switch updates.status {
        case .failed(let message):
            return "\(version) · \(message)"
        default:
            guard let checked = updates.lastChecked else { return version }
            let day: Date.FormatStyle.DateStyle = Calendar.current.isDateInToday(checked) ? .omitted : .abbreviated
            return "\(version) · Last checked \(checked.formatted(date: day, time: .shortened))"
        }
    }
}
