import SwiftUI

/// A rounded rectangle with continuous ("squircle") corners, used for every rounded
/// surface in the app so corners look consistent.
struct Squircle: InsettableShape {
    var radius: CGFloat
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = max(0, radius - insetAmount)
        return RoundedRectangle(cornerRadius: r, style: .continuous)
            .path(in: rect.insetBy(dx: insetAmount, dy: insetAmount))
    }

    func inset(by amount: CGFloat) -> Squircle {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

extension View {
    func squircle(_ color: Color, radius: CGFloat = Theme.R.lg) -> some View {
        background(Squircle(radius: radius).fill(color))
    }

    func squircleStroke(_ color: Color, lineWidth: CGFloat = 1, radius: CGFloat = Theme.R.lg) -> some View {
        overlay(Squircle(radius: radius).strokeBorder(color, lineWidth: lineWidth))
    }

    func squircleClip(radius: CGFloat = Theme.R.lg) -> some View {
        clipShape(Squircle(radius: radius))
    }
}
