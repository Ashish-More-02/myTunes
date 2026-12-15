import SwiftUI

/// Shuffle · previous · play/pause · next · repeat. Used by the player bar and the
/// menu-bar player, so both always behave the same.
struct TransportControls: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    var body: some View {
        HStack(spacing: 14) {
            modeButton(symbol: "shuffle", isOn: player.isShuffled,
                       help: player.isShuffled ? "Shuffle: On" : "Shuffle: Off") {
                player.toggleShuffle()
            }

            ChromeButton(size: 42, radius: Theme.R.md, scheme: scheme) {
                player.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 20, weight: .semibold))
            }
            .accessibilityLabel("Previous")

            PlayPauseButton(player: player, scheme: scheme)

            ChromeButton(size: 42, radius: Theme.R.md, scheme: scheme) {
                player.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 20, weight: .semibold))
            }
            .accessibilityLabel("Next")

            modeButton(symbol: player.repeatMode.symbolName, isOn: player.repeatMode != .off,
                       help: player.repeatMode.helpText) {
                player.cycleRepeatMode()
            }
        }
    }

    /// A small shuffle / repeat toggle: accent-coloured with a dot underneath when on.
    private func modeButton(symbol: String, isOn: Bool, help: String,
                            action: @escaping () -> Void) -> some View {
        ChromeButton(size: 34, radius: Theme.R.md, scheme: scheme, action: action) {
            VStack(spacing: 2) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                Circle()
                    .frame(width: 4, height: 4)
                    .opacity(isOn ? 1 : 0)
            }
            .foregroundColor(isOn ? Theme.accent(scheme) : Theme.secondaryText(scheme))
            .offset(y: 3)
        }
        .help(help)
        .accessibilityLabel(help)
    }
}
