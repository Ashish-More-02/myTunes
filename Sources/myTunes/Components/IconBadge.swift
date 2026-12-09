import SwiftUI

/// A white SF Symbol on a coloured, softly lit squircle, like the icons in System Settings.
struct IconBadge: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.5, weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                ZStack {
                    Squircle(radius: size * 0.27).fill(color)
                    Squircle(radius: size * 0.27).fill(
                        LinearGradient(colors: [.white.opacity(0.28), .clear],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    Squircle(radius: size * 0.27)
                        .strokeBorder(Color.black.opacity(0.12), lineWidth: 0.5)
                }
            )
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
    }
}
