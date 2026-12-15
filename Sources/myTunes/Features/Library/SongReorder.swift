import SwiftUI
import AppKit

// MARK: - Controller

/// Drives drag-to-rearrange in the Library's Edit Order mode.
///
/// Instead of the system drag (whose lift/drop animation can't be styled), the
/// dragged song is drawn as a floating card above the list:
///
/// 1. **Lift** — the card starts exactly over the row, then springs into a
///    compact card under the pointer while the row's slot is left empty.
/// 2. **Drag** — as the pointer enters another row, the song takes that row's
///    place and the other rows slide out of the way. Moves only change
///    `liveOrder`, a local copy of the order, so the player (and with it the
///    sidebar and saved settings) is untouched until the drop. Near the top/bottom edge
///    the list scrolls by itself, smoothly, faster the closer the pointer is
///    to the edge.
/// 3. **Drop** — the new order is saved once, and the card springs back to full
///    size into the song's new slot, then hands over to the real row.
///
/// All geometry is in the `space` coordinate space, set on the view that holds
/// the Library's ScrollView, so the card stays put while the list scrolls.
@MainActor
final class SongReorderController: ObservableObject {
    static let space = "songReorderSpace"

    /// Spring for the lift and drop morph.
    static let morph = Animation.spring(response: 0.34, dampingFraction: 0.8)
    /// Spring for rows sliding out of the way.
    static let shuffle = Animation.spring(response: 0.28, dampingFraction: 0.86)
    /// Size of the lifted card.
    static let liftedSize = CGSize(width: 340, height: 64)

    // Only these change rarely (lift / drop), so views observing the controller
    // redraw only then. The pointer and row frames change every frame and are
    // kept out of `@Published` so they never redraw the whole list.

    /// The song being dragged, or settling back into place after a drop.
    @Published private(set) var dragging: Song?
    /// `true` while the card is lifted (compact, under the pointer);
    /// `false` while it sits over the song's slot at full row size.
    @Published private(set) var lifted = false
    /// Track number shown on the card at full size (its slot's position).
    @Published private(set) var dragIndex = 0
    /// The list's order while a song is lifted (song URLs); `nil` otherwise.
    /// The list shows this instead of the player's order during a drag.
    @Published private(set) var liveOrder: [URL]?

    /// The pointer, observed only by the floating card.
    let pointer = DragPointer()
    /// Frames of the visible rows, reported by the rows while editing.
    var rowFrames: [URL: CGRect] = [:] {
        didSet {
            staleUntil = 0
            // Rows also move under a still pointer while auto-scrolling.
            if lifted { moveUnderPointer() }
        }
    }

    /// The ScrollView's visible area, for auto-scrolling.
    var viewport: CGRect = .zero
    /// The AppKit scroll view behind the Library's SwiftUI ScrollView,
    /// scrolled directly for smooth auto-scroll (see `ScrollViewFinder`).
    weak var scrollView: NSScrollView?
    weak var player: MusicPlayer?

    /// After a move, frames are stale until the rows report their new ones (or
    /// this time passes, so a missed report can never freeze the drag); until
    /// then a stale frame could swap the song straight back.
    private var staleUntil: CFTimeInterval = 0
    /// The view whose order is being edited, fixed when the song is lifted.
    private var liveScope: URL?
    /// Bumped on every lift/drop so an old drop's clean-up can't end a new drag.
    private var generation = 0

    /// Auto-scroll speed in points per second; negative scrolls up.
    private var autoscrollSpeed: CGFloat = 0
    private var displayLink: CVDisplayLink?
    private var lastTick: CFTimeInterval = 0

    /// Height of the zone at the top/bottom edge that starts auto-scrolling.
    private static let edgeZone: CGFloat = 70
    /// Auto-scroll speed with the pointer right at (or past) the edge.
    private static let maxSpeed: CGFloat = 1100

    nonisolated init() {}

    deinit {
        if let displayLink { CVDisplayLinkStop(displayLink) }
    }

    // MARK: Gesture

    func dragChanged(_ song: Song, location: CGPoint) {
        if dragging?.url != song.url || !lifted {
            begin(song, at: location)
        } else {
            pointer.location = location
        }
        moveUnderPointer()
        updateAutoscroll()
    }

    /// Drops the song. Safe to call more than once (the gesture's end and its
    /// reset both call it); only the first call after a lift does anything.
    func dragEnded() {
        guard dragging != nil, lifted else { return }
        stopAutoscroll()
        NSCursor.pop()
        generation += 1
        let token = generation
        dragIndex = currentIndex()
        commitLiveOrder()
        withAnimation(Self.morph) { lifted = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self, self.generation == token else { return }
            self.dragging = nil
        }
    }

    /// Ends any drag at once, e.g. when leaving Edit Order mode.
    /// Row frames are kept: the rows keep reporting them while editing.
    func cancel() {
        if lifted { NSCursor.pop() }
        stopAutoscroll()
        generation += 1
        lifted = false
        dragging = nil
        liveOrder = nil
        liveScope = nil
    }

    // MARK: Internals

    private func begin(_ song: Song, at location: CGPoint) {
        if lifted { NSCursor.pop() }
        generation += 1
        pointer.location = location
        if liveOrder == nil, let player {
            liveOrder = player.displayedSongs.map(\.url)
            liveScope = player.displayedScopeKey
        }
        dragging = song          // appears exactly over the row…
        dragIndex = currentIndex()
        lifted = false
        staleUntil = 0
        NSCursor.closedHand.push()
        withAnimation(Self.morph) { lifted = true }   // …then shrinks to the pointer
    }

    private func currentIndex() -> Int {
        guard let song = dragging else { return 0 }
        if let liveOrder { return liveOrder.firstIndex(of: song.url) ?? 0 }
        return player?.displayedSongs.firstIndex { $0.url == song.url } ?? 0
    }

    /// Saves the dragged order to the player (once per drop) and hands the list
    /// back to the player's order. Both happen in the same update, so the rows
    /// don't flicker.
    private func commitLiveOrder() {
        if let order = liveOrder, let scope = liveScope, let player {
            player.setSongOrder(order, scopeKey: scope)
        }
        liveOrder = nil
        liveScope = nil
    }

    /// Moves the dragged song into the place of the row under the pointer.
    /// Dragging down lands after the target, dragging up lands before it.
    private func moveUnderPointer() {
        guard CACurrentMediaTime() >= staleUntil,
              let song = dragging, var order = liveOrder else { return }
        let y = pointer.location.y
        guard let target = rowFrames.first(where: { url, frame in
            url != song.url && frame.minY <= y && y < frame.maxY
        })?.key,
              let from = order.firstIndex(of: song.url),
              let to = order.firstIndex(of: target) else { return }
        // After removing `from`, inserting at `to` puts the song after the target
        // when moving down and before it when moving up.
        order.insert(order.remove(at: from), at: to)
        // Only a move that happened waits for new frames, so a no-op can't stall the drag.
        staleUntil = CACurrentMediaTime() + 0.25
        withAnimation(Self.shuffle) { liveOrder = order }
    }

    // MARK: Auto-scroll

    /// Sets the scroll speed from how deep the pointer is in an edge zone,
    /// easing in so scrolling starts gently.
    private func updateAutoscroll() {
        let zone = Self.edgeZone
        let y = pointer.location.y
        var depth: CGFloat = 0
        if y < viewport.minY + zone {
            depth = -min(1, (viewport.minY + zone - y) / zone)
        } else if y > viewport.maxY - zone {
            depth = min(1, (y - (viewport.maxY - zone)) / zone)
        }
        autoscrollSpeed = depth * abs(depth) * Self.maxSpeed

        if autoscrollSpeed == 0 {
            stopAutoscroll()
        } else {
            startDisplayLink()
        }
    }

    /// Ticks once per screen refresh, so every frame scrolls an even amount.
    private func startDisplayLink() {
        guard displayLink == nil else { return }
        var link: CVDisplayLink?
        CVDisplayLinkCreateWithActiveCGDisplays(&link)
        guard let link else { return }
        // The handler holds the controller weakly: a tick that is already running
        // or queued when the controller goes away just does nothing.
        CVDisplayLinkSetOutputHandler(link) { [weak self] _, _, _, _, _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.autoscrollTick() }
            }
            return kCVReturnSuccess
        }
        lastTick = CACurrentMediaTime()
        displayLink = link
        CVDisplayLinkStart(link)
    }

    /// Scrolls by `speed × elapsed time`, so motion is even whatever the frame rate.
    private func autoscrollTick() {
        let now = CACurrentMediaTime()
        let dt = min(now - lastTick, 1.0 / 30)
        lastTick = now
        guard displayLink != nil else { return }
        guard lifted, autoscrollSpeed != 0,
              let scrollView, let document = scrollView.documentView else { return stopAutoscroll() }

        let clip = scrollView.contentView
        let maxY = max(0, document.frame.height - clip.bounds.height)
        let delta = autoscrollSpeed * CGFloat(dt) * (document.isFlipped ? 1 : -1)
        let y = min(max(clip.bounds.origin.y + delta, 0), maxY)
        guard y != clip.bounds.origin.y else { return }
        clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: y))
        scrollView.reflectScrolledClipView(clip)
    }

    private func stopAutoscroll() {
        autoscrollSpeed = 0
        if let displayLink { CVDisplayLinkStop(displayLink) }
        displayLink = nil
    }
}

/// The drag pointer, in `SongReorderController.space`. Separate from the
/// controller so only the floating card redraws as the pointer moves.
@MainActor
final class DragPointer: ObservableObject {
    @Published var location: CGPoint = .zero
    nonisolated init() {}
}

// MARK: - Drag gesture

extension View {
    /// Makes this row draggable in Edit Order mode.
    func songReorderDrag(_ song: Song, controller: SongReorderController) -> some View {
        modifier(SongReorderDrag(song: song, controller: controller))
    }
}

/// The drag gesture for one row. `@GestureState` resets even when the system
/// cancels the gesture without calling `onEnded`, so a drag is always dropped:
/// the card never stays lifted and auto-scroll never keeps running on its own.
private struct SongReorderDrag: ViewModifier {
    let song: Song
    let controller: SongReorderController
    @GestureState private var isActive = false

    func body(content: Content) -> some View {
        content
            .gesture(
                DragGesture(minimumDistance: 3, coordinateSpace: .named(SongReorderController.space))
                    .updating($isActive) { _, active, _ in active = true }
                    .onChanged { controller.dragChanged(song, location: $0.location) }
                    .onEnded { _ in controller.dragEnded() }
            )
            .onChange(of: isActive) { active in
                if !active { controller.dragEnded() }
            }
    }
}

// MARK: - Row frames

/// Collects each row's frame (in `SongReorderController.space`) while editing.
struct SongRowFramesKey: PreferenceKey {
    static var defaultValue: [URL: CGRect] = [:]
    static func reduce(value: inout [URL: CGRect], nextValue: () -> [URL: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

extension View {
    /// Reports this row's frame for drag-to-rearrange.
    func reportsSongRowFrame(_ url: URL) -> some View {
        background(GeometryReader { geo in
            Color.clear.preference(
                key: SongRowFramesKey.self,
                value: [url: geo.frame(in: .named(SongReorderController.space))]
            )
        })
    }
}

// MARK: - Floating card

/// The dragged song drawn above the list. Laid out like `SongRow` so that at
/// full size it lines up exactly with the real row; when lifted it narrows into
/// a compact card with a shadow.
struct FloatingSongCard: View {
    @ObservedObject var controller: SongReorderController
    let scheme: ColorScheme

    var body: some View {
        if let song = controller.dragging {
            PositionedCard(
                song: song,
                lifted: controller.lifted,
                index: controller.dragIndex,
                slot: controller.rowFrames[song.url],
                pointer: controller.pointer,
                scheme: scheme
            )
        }
    }
}

/// The card itself; observes only the pointer, so following the mouse
/// redraws nothing else.
private struct PositionedCard: View {
    let song: Song
    let lifted: Bool
    let index: Int
    let slot: CGRect?
    @ObservedObject var pointer: DragPointer
    let scheme: ColorScheme

    var body: some View {
        let atSlot = !lifted && slot != nil
        let size = atSlot ? slot!.size : SongReorderController.liftedSize
        let center = atSlot ? CGPoint(x: slot!.midX, y: slot!.midY) : pointer.location

        card(song, lifted: lifted)
            .frame(width: size.width, height: size.height)
            .scaleEffect(lifted ? 1.03 : 1)
            .position(center)
            .allowsHitTesting(false)
    }

    private func card(_ song: Song, lifted: Bool) -> some View {
        HStack(spacing: 12) {
            Text("\(index + 1)")
                .foregroundColor(Theme.secondaryText(scheme))
                .font(.callout.monospacedDigit())
                .frame(width: lifted ? 0 : 32, alignment: .leading)
                .opacity(lifted ? 0 : 1)
                .clipped()

            ArtworkView(url: song.url, size: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(song.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Theme.text(scheme))
                    .lineLimit(1)
                Text(song.artist)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.secondaryText(scheme))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(song.duration.formattedDuration)
                .font(.system(size: 13).monospacedDigit())
                .foregroundColor(Theme.secondaryText(scheme))
                .frame(width: lifted ? 0 : 90, alignment: .trailing)
                .opacity(lifted ? 0 : 1)
                .clipped()
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(lifted ? Theme.accent(scheme) : Theme.secondaryText(scheme))
                .frame(width: 24)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            ZStack {
                Squircle(radius: Theme.R.lg)
                    .fill(Theme.hover(scheme))
                    .opacity(lifted ? 0 : 1)
                Color.clear
                    .themedSurface(.panel, scheme: scheme, radius: Theme.R.lg)
                    .opacity(lifted ? 1 : 0)
            }
        )
        .squircleStroke(Theme.accent(scheme).opacity(lifted ? 0.55 : 0), lineWidth: 1.5, radius: Theme.R.lg)
        .shadow(color: .black.opacity(lifted ? 0.28 : 0), radius: lifted ? 18 : 0, y: lifted ? 10 : 0)
    }
}

// MARK: - Scroll view access

/// Placed inside a SwiftUI ScrollView's content, hands the AppKit scroll view
/// behind it to `onFind`, so it can be scrolled a few points at a time.
struct ScrollViewFinder: NSViewRepresentable {
    let onFind: (NSScrollView) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let scrollView = view.enclosingScrollView { onFind(scrollView) }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
