import SwiftUI

/// The "Queue" screen: what will play next, with reorder / remove / clear.
struct QueueView: View {
    @ObservedObject var player: MusicPlayer
    let scheme: ColorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 32)
                .padding(.top, 32)
                .padding(.bottom, 16)

            if player.playbackQueue.isEmpty {
                emptyState
            } else {
                queueList
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("UP NEXT")
                    .font(.caption.bold())
                    .foregroundColor(Theme.secondaryText(scheme))
                Text("Queue")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(Theme.text(scheme))
                Text(subtitle)
                    .font(.title3)
                    .foregroundColor(Theme.secondaryText(scheme))
            }
            Spacer()
            if !player.playbackQueue.isEmpty {
                Button {
                    player.clearQueue()
                } label: {
                    Label("Clear Queue", systemImage: "trash")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(SquircleButtonStyle(variant: .destructive, scheme: scheme))
            }
        }
    }

    private var subtitle: String {
        let count = player.playbackQueue.count
        return count == 0 ? "Nothing queued" : "\(count) song\(count == 1 ? "" : "s")"
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "list.bullet.indent")
                .font(.system(size: 40))
                .foregroundColor(Theme.secondaryText(scheme).opacity(0.6))
            Text("Play a song or use \"Add to Queue\" to fill the queue.")
                .font(.title3)
                .foregroundColor(Theme.secondaryText(scheme))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }

    private var queueList: some View {
        ScrollView {
            VStack(spacing: 0) {
                SongListHeader(scheme: scheme)

                ForEach(Array(player.playbackQueue.enumerated()), id: \.element.id) { index, song in
                    SongRow(
                        index: index,
                        song: song,
                        isCurrent: player.currentIndex == index,
                        isPlaying: player.currentIndex == index && player.isPlaying,
                        scheme: scheme,
                        player: player
                    ) {
                        if player.currentIndex == index {
                            player.togglePlayPause()
                        } else {
                            player.playQueueItem(at: index)
                        }
                    }
                    .draggable(song.url)
                    .contextMenu { queueItemMenu(at: index) }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 32)
        }
    }

    @ViewBuilder
    private func queueItemMenu(at index: Int) -> some View {
        Button { player.playQueueItem(at: index) } label: {
            Label("Play", systemImage: "play")
                .labelStyle(.titleAndIcon)
        }
        Divider()
        Button {
            withAnimation(.listReorder) {
                player.moveQueueItemUp(at: index)
            }
        } label: {
            Label("Move Up", systemImage: "arrow.up")
                .labelStyle(.titleAndIcon)
        }
        .disabled(index == 0)
        Button {
            withAnimation(.listReorder) {
                player.moveQueueItemDown(at: index)
            }
        } label: {
            Label("Move Down", systemImage: "arrow.down")
                .labelStyle(.titleAndIcon)
        }
        .disabled(index == player.playbackQueue.count - 1)
        Divider()
        Button(role: .destructive) {
            withAnimation(.listReorder) {
                player.removeFromQueue(at: index)
            }
        } label: {
            Label("Remove from Queue", systemImage: "minus.circle")
                .labelStyle(.titleAndIcon)
        }
    }
}
