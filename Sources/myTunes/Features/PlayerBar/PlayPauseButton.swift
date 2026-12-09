import SwiftUI

/// The large round accent-coloured play/pause button in the player bar.
struct PlayPauseButton: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme
    @State private var hover = false
    @State private var pressed = false

    var body: some View {
        Button {
            player.togglePlayPause()
        } label: {
            ZStack {
                Circle()
                    .fill(Theme.accent(scheme))
                    .shadow(color: Theme.accent(scheme).opacity(hover ? 0.45 : 0.25),
                            radius: hover ? 10 : 6, y: 2)
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.onAccent(scheme))
                    .offset(x: player.isPlaying ? 0 : 1) // optically centre the play triangle
            }
            .frame(width: 50, height: 50)
            .scaleEffect(pressed ? 0.93 : (hover ? 1.04 : 1))
            .animation(.easeOut(duration: 0.12), value: hover)
            .animation(.easeOut(duration: 0.1), value: pressed)
            .contentShape(Circle())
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
