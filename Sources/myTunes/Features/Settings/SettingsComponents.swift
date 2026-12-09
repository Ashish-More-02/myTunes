import SwiftUI

// Building blocks for the macOS System Settings–style layout used by every
// settings section: a titled rounded group containing rows separated by inset dividers.

/// A titled, rounded card holding a column of settings rows.
struct SettingsGroup<Content: View>: View {
    let title: String
    let scheme: ColorScheme
    @ViewBuilder var content: () -> Content

    init(_ title: String, scheme: ColorScheme, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.scheme = scheme
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.text(scheme).opacity(0.85))
                .padding(.leading, 4)
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .themedSurface(.panel, scheme: scheme, radius: Theme.R.lg)
            .squircleStroke(Theme.divider(scheme), radius: Theme.R.lg)
        }
    }
}

/// One row of a settings group: coloured icon badge, title, optional subtitle, control on the right.
struct SettingsRow<Trailing: View>: View {
    let icon: String
    let color: Color
    let title: String
    var subtitle: String? = nil
    let scheme: ColorScheme
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 14) {
            IconBadge(systemName: icon, color: color, size: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Theme.text(scheme))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.secondaryText(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 20)
            trailing()
        }
        .padding(.vertical, 12)
    }
}

/// A read-only settings row: icon, label, and a selectable value on the right.
struct SettingsInfoRow: View {
    let icon: String
    let color: Color
    let title: String
    let value: String
    let scheme: ColorScheme

    var body: some View {
        SettingsRow(icon: icon, color: color, title: title, scheme: scheme) {
            Text(value)
                .font(.system(size: 14))
                .foregroundColor(Theme.secondaryText(scheme))
                .lineLimit(1)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }
}

/// Hairline between rows, inset to line up with the row titles (past the icon).
struct SettingsDivider: View {
    let scheme: ColorScheme

    var body: some View {
        Theme.divider(scheme)
            .frame(height: 1)
            .padding(.leading, 46)
    }
}

/// A row of right-aligned action buttons at the bottom of a group.
struct SettingsButtonRow<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 10) {
            Spacer()
            content()
        }
        .padding(.vertical, 14)
    }
}

/// A keyboard key cap, e.g. "Space".
struct Keycap: View {
    let text: String
    let scheme: ColorScheme

    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(Theme.text(scheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .squircle(Theme.hover(scheme), radius: Theme.R.xs)
            .squircleStroke(Theme.secondaryText(scheme).opacity(0.35), radius: Theme.R.xs)
            .shadow(color: .black.opacity(0.12), radius: 0, y: 1)
    }
}
