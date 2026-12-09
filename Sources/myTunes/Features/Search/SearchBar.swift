import SwiftUI

/// The search field at the top of the Library screen, with a clear button.
struct SearchBar: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    let scheme: ColorScheme

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Theme.secondaryText(scheme))
            TextField("Search all songs by title, artist, or album", text: $text)
                .textFieldStyle(.plain)
                .focused(focused)
                .foregroundColor(Theme.text(scheme))
                .font(.system(size: 15))
            if !text.isEmpty {
                ChromeButton(size: 22, radius: 11, scheme: scheme) {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.secondaryText(scheme))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .themedSurface(.panel, scheme: scheme, radius: Theme.R.lg)
        .squircleStroke(Theme.secondaryText(scheme).opacity(0.18), radius: Theme.R.lg)
    }
}
