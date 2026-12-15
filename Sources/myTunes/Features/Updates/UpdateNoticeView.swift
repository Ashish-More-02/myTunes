import SwiftUI

/// The "Update available" card at the bottom of the sidebar. Clicking it installs
/// the update (same as Settings → Updates); while installing it shows progress, and
/// once saved to Downloads a click shows it in Finder.
/// The × hides it until a newer version comes out.
struct UpdateNoticeView: View {
    @ObservedObject var updates: UpdateState
    let scheme: ColorScheme

    var body: some View {
        if updates.showsSidebarNotice, let release = updates.availableRelease {
            HStack(spacing: 10) {
                Button(action: { updates.performPrimaryAction(release) }) {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(Theme.accent(scheme))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Theme.text(scheme))
                            detail(release)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(updates.installPhase.isBusy)
                .help(updates.installButtonTitle(for: release))

                if !updates.installPhase.isBusy {
                    Button(action: { withAnimation { updates.skip(release) } }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.secondaryText(scheme))
                            .frame(width: 22, height: 22)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Hide until the next version")
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .squircle(Theme.accent(scheme).opacity(0.12), radius: Theme.R.md)
            .squircleStroke(Theme.accent(scheme).opacity(0.3), radius: Theme.R.md)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .transition(.opacity)
        }
    }

    private var title: String {
        switch updates.installPhase {
        case .downloading: return "Downloading update…"
        case .installing: return "Installing…"
        case .failed: return "Update failed"
        case .savedToDownloads: return "Saved to Downloads"
        case .idle: return "Update available"
        }
    }

    @ViewBuilder
    private func detail(_ release: ReleaseInfo) -> some View {
        if case .downloading(let fraction) = updates.installPhase {
            ProgressView(value: fraction)
                .tint(Theme.accent(scheme))
        } else {
            Text(detailText(release))
                .font(.system(size: 12))
                .foregroundColor(Theme.secondaryText(scheme))
                .lineLimit(2)
        }
    }

    private func detailText(_ release: ReleaseInfo) -> String {
        switch updates.installPhase {
        case .failed: return "Click to try again"
        case .savedToDownloads: return "Drag it into Applications to finish"
        case .installing: return "myTunes will reopen"
        default: return "myTunes \(release.version) · \(updates.installButtonTitle(for: release))"
        }
    }
}
