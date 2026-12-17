#if PREMIUM
import MyTunesPro
import SwiftUI

/// The myTunes Pro page, opened from Settings → myTunes Pro → Explore all Pro
/// features. Lists every Pro feature (from `ProCatalog` in the private package),
/// one section each, with its controls. Without a license the features are
/// shown as a preview and can't be used.
///
/// Pro features live here rather than in Settings, to keep Settings short.
/// To add a feature: an entry in `ProCatalog`, then a case in `content(for:)`.
struct ProFeaturesView: View {
    let scheme: ColorScheme
    /// Back to Settings.
    let onBack: () -> Void
    @ObservedObject private var license = ProLicenseManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                backButton
                header
                if !license.isUnlocked { lockedNotice }
                ForEach(ProCatalog.items) { item in
                    section(for: item)
                }
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Feature sections

    private func section(for item: ProCatalog.Item) -> some View {
        SettingsGroup(item.title, scheme: scheme) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    LineIcon(systemName: item.icon, size: 18)
                        .foregroundColor(Theme.text(scheme))
                    Text(item.detail)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.secondaryText(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                content(for: item)
            }
            .padding(.vertical, 16)
        }
    }

    /// The controls for each Pro feature, by `ProCatalog.Item.id`.
    @ViewBuilder
    private func content(for item: ProCatalog.Item) -> some View {
        switch item.id {
        case "themes":
            ProThemesGrid(scheme: scheme, enabled: license.isUnlocked)
        default:
            EmptyView()
        }
    }

    // MARK: - Header

    private var backButton: some View {
        Button(action: onBack) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                Text("Settings")
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundColor(Theme.accent(scheme))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Back to Settings")
    }

    private var header: some View {
        HStack(spacing: 16) {
            LineIcon(systemName: "sparkles", size: 34, weight: .light)
                .foregroundColor(Theme.text(scheme))
            VStack(alignment: .leading, spacing: 4) {
                Text("myTunes Pro")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text(license.isUnlocked
                     ? "Thanks for supporting myTunes. Everything below is yours"
                     : "Everything included with myTunes Pro")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.secondaryText(scheme))
            }
        }
    }

    private var lockedNotice: some View {
        SettingsGroup("Locked", scheme: scheme) {
            SettingsRow(icon: "lock",
                        title: "These features are a preview",
                        subtitle: "Enter your license key in Settings → myTunes Pro to unlock them",
                        scheme: scheme) {
                Button("Enter Key", action: onBack)
                    .buttonStyle(SquircleButtonStyle(variant: .prominent, scheme: scheme))
                    .fixedSize()
            }
        }
    }
}
#endif
