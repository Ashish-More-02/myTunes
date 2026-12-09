import SwiftUI

/// One navigation entry in the sidebar (Library / Queue / Settings).
struct NavRow: View {
    let icon: String
    var tint: Color = .gray
    let label: String
    let isActive: Bool
    let scheme: ColorScheme
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                IconBadge(systemName: icon, color: tint, size: 26)
                Text(label)
                    .font(.system(size: 15, weight: isActive ? .semibold : .medium))
                Spacer()
            }
            .padding(.vertical, 9)
            .padding(.horizontal, 12)
            .foregroundColor(isActive ? Theme.accent(scheme) : Theme.text(scheme))
            .squircle((isActive || hover) ? Theme.hover(scheme) : Color.clear, radius: Theme.R.md)
            .contentShape(Squircle(radius: Theme.R.md))
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}
