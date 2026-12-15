import AppKit

/// The menu-bar icon: a filled rounded square with a beamed pair of eighth notes
/// cut out of it.
///
/// SF Symbols has no such glyph, so it's drawn here. It's a template image, so
/// macOS tints it to match the menu bar (light, dark, or highlighted). The drawing
/// handler is vector, so it stays sharp on every display; it's built once and reused.
enum MenuBarIcon {
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            // A transparency layer keeps the cut-out confined to the square.
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 4.5, yRadius: 4.5).fill()

            // Punch the notes out of the square, so the menu bar shows through them.
            ctx.setBlendMode(.destinationOut)
            notesPath().fill()
            ctx.endTransparencyLayer()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "myTunes"
        return image
    }()

    /// Two tilted note heads, their stems, and a slanted beam joining them,
    /// in the icon's 18×18 point space (origin bottom-left).
    private static func notesPath() -> NSBezierPath {
        let path = NSBezierPath()

        func head(at center: NSPoint) {
            let oval = NSBezierPath(ovalIn: NSRect(x: -2.35, y: -1.75, width: 4.7, height: 3.5))
            var transform = AffineTransform(translationByX: center.x, byY: center.y)
            transform.rotate(byDegrees: 22)
            oval.transform(using: transform)
            path.append(oval)
        }
        head(at: NSPoint(x: 5.3, y: 5.0))
        head(at: NSPoint(x: 11.7, y: 6.2))

        path.appendRect(NSRect(x: 6.25, y: 5.3, width: 1.5, height: 7.6))   // left stem
        path.appendRect(NSRect(x: 12.65, y: 6.5, width: 1.5, height: 7.6))  // right stem

        let beam = NSBezierPath()
        beam.move(to: NSPoint(x: 6.25, y: 10.7))
        beam.line(to: NSPoint(x: 14.15, y: 12.1))
        beam.line(to: NSPoint(x: 14.15, y: 14.8))
        beam.line(to: NSPoint(x: 6.25, y: 13.4))
        beam.close()
        path.append(beam)

        return path
    }
}
