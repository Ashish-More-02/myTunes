import Foundation

extension TimeInterval {
    /// `m:ss` for display in song lists and the player bar (e.g. `3:07`, `61:30`).
    /// Invalid or negative values show as `0:00`.
    var formattedDuration: String {
        guard isFinite, !isNaN, self >= 0 else { return "0:00" }
        let t = Int(self)
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}
