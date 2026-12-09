import SwiftUI

/// A capsule segmented control with a sliding "thumb", used for theme pickers in Settings.
struct SquircleSegmented<T: Hashable>: View {
    @Binding var selection: T
    let options: [(value: T, label: String, icon: String?)]
    let scheme: ColorScheme
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                segment(for: option)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(Theme.hover(scheme).opacity(0.7))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Theme.divider(scheme), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func segment(for option: (value: T, label: String, icon: String?)) -> some View {
        let isSelected = selection == option.value
        Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                selection = option.value
            }
        } label: {
            HStack(spacing: 6) {
                if let icon = option.icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(option.label)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(isSelected ? Theme.accent(scheme) : Theme.secondaryText(scheme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 12)
            .background(
                ZStack {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(scheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.95))
                            .shadow(color: Color.black.opacity(scheme == .dark ? 0.25 : 0.08),
                                    radius: 3, y: 1)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
