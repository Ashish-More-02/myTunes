import SwiftUI

/// A borderless icon button that shows a squircle highlight on hover and shrinks
/// slightly while pressed. Used for transport controls, chevrons and small "+" buttons.
struct ChromeButton<Label: View>: View {
    var size: CGFloat = 32
    var radius: CGFloat = Theme.R.md
    var scheme: ColorScheme
    var action: () -> Void
    @ViewBuilder var label: () -> Label
    @State private var hover = false
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            label()
                .frame(width: size, height: size)
                .foregroundColor(Theme.text(scheme))
                .background(
                    Squircle(radius: radius)
                        .fill(hover ? Theme.hover(scheme) : Color.clear)
                )
                .contentShape(Squircle(radius: radius))
                .scaleEffect(pressed ? 0.92 : 1)
                .animation(.easeOut(duration: 0.1), value: pressed)
                .animation(.easeOut(duration: 0.12), value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in pressed = false }
        )
    }
}
