#if PREMIUM
import MyTunesPro
import SwiftUI

/// Settings → myTunes Pro: the license key, and a link to the Pro page
/// (`ProFeaturesView`), which lists every Pro feature. Pro features themselves
/// live on that page, not in Settings, to keep Settings short.
/// Only in Pro builds (see Package.swift); the license check runs offline in
/// the private MyTunesPro package.
struct ProSettingsSection: View {
    @ObservedObject private var license = ProLicenseManager.shared
    let scheme: ColorScheme
    /// Opens the Pro page.
    let onExplore: () -> Void

    @State private var keyText = ""
    @State private var error: String?

    var body: some View {
        SettingsGroup("myTunes Pro", scheme: scheme) {
            switch license.status {
            case .free:
                entryRow
            case .active(let info):
                SettingsRow(icon: "checkmark.seal",
                            title: "myTunes Pro is active",
                            subtitle: "Licensed to \(info.email) · Updates included until \(info.updatesUntil)",
                            scheme: scheme) {
                    removeButton
                }
            case .updatesExpired(let info):
                SettingsRow(icon: "exclamationmark.triangle",
                            title: "This version needs a license renewal",
                            subtitle: "Your updates ended on \(info.updatesUntil) (\(info.email)). Earlier versions stay unlocked, or renew to use this one",
                            scheme: scheme) {
                    removeButton
                }
                SettingsDivider(scheme: scheme)
                entryRow
            }
            SettingsDivider(scheme: scheme)
            exploreRow
        }
    }

    // MARK: - Rows

    private var entryRow: some View {
        SettingsRow(icon: "key",
                    title: "License key",
                    subtitle: error ?? "Paste the key from your purchase email. It's checked on this Mac; nothing is sent anywhere",
                    scheme: scheme) {
            HStack(spacing: 10) {
                LicenseKeyField(text: $keyText, hasError: error != nil, scheme: scheme, onSubmit: activate)
                    .frame(width: 300)
                Button("Activate", action: activate)
                    .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
                    .disabled(keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .fixedSize()
        }
        .onChange(of: keyText) { _ in error = nil }
    }

    /// The whole row is the button: opens the Pro page.
    private var exploreRow: some View {
        Button(action: onExplore) {
            SettingsRow(icon: "sparkles",
                        title: "Explore all Pro features",
                        subtitle: license.isUnlocked
                            ? "Use your Pro styles and everything else included"
                            : "See everything included with myTunes Pro",
                        scheme: scheme) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.secondaryText(scheme))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var removeButton: some View {
        Button("Remove License") { license.deactivate() }
            .buttonStyle(SquircleButtonStyle(variant: .tinted, scheme: scheme))
            .fixedSize()
    }

    private func activate() {
        do {
            try license.activate(keyText)
            keyText = ""
            error = nil
        } catch {
            self.error = "\(error)"
        }
    }
}

// MARK: - Key field

/// The license-key input, styled like the app's search bar: key icon, monospaced
/// text, a Paste button while empty, and an accent outline while focused
/// (red-tinted after a rejected key).
private struct LicenseKeyField: View {
    @Binding var text: String
    let hasError: Bool
    let scheme: ColorScheme
    let onSubmit: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "key")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.secondaryText(scheme))
            TextField("Paste license key", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(Theme.text(scheme))
                .lineLimit(1)
                .truncationMode(.middle)
                .focused($focused)
                .onSubmit(onSubmit)
            if text.isEmpty {
                ChromeButton(size: 24, radius: Theme.R.xs, scheme: scheme) {
                    if let s = NSPasteboard.general.string(forType: .string) { text = s }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.secondaryText(scheme))
                }
                .help("Paste from clipboard")
            } else {
                ChromeButton(size: 24, radius: Theme.R.xs, scheme: scheme) {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.secondaryText(scheme))
                }
                .help("Clear")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .themedSurface(.panel, scheme: scheme, radius: Theme.R.md)
        .squircleStroke(strokeColor, lineWidth: focused || hasError ? 1.5 : 1, radius: Theme.R.md)
        .animation(.easeOut(duration: 0.15), value: focused)
    }

    private var strokeColor: Color {
        if hasError { return Color.red.opacity(0.7) }
        return focused ? Theme.accent(scheme).opacity(0.8) : Theme.secondaryText(scheme).opacity(0.25)
    }
}
#endif
