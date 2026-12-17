import SwiftUI

/// A plain outline SF Symbol in the surrounding text colour, with no badge behind it.
/// Used for list and navigation rows. It sits in a fixed square frame so labels line up.
struct LineIcon: View {
    let systemName: String
    var size: CGFloat = 17
    var weight: Font.Weight = .regular

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size, weight: weight))
            .symbolRenderingMode(.monochrome)
            .frame(width: size * 1.4, height: size * 1.4)
    }
}
