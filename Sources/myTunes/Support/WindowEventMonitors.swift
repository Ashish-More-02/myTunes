import SwiftUI
import AppKit

/// App-wide keyboard and mouse handling that SwiftUI can't express directly.
///
/// - **Space** toggles play/pause, unless a text field is being edited.
/// - **Esc** while editing a text field drops focus (and is swallowed).
/// - **Clicking** anywhere outside the focused text field drops its focus.
///
/// Uses `NSEvent` local monitors, installed on appear and removed on disappear.
private struct WindowEventMonitors: ViewModifier {
    let onSpacebar: () -> Void

    @State private var keyMonitor: Any?
    @State private var mouseMonitor: Any?

    private enum KeyCode {
        static let space: UInt16 = 49
        static let escape: UInt16 = 53
    }

    func body(content: Content) -> some View {
        content
            .onAppear { install() }
            .onDisappear { remove() }
    }

    private func install() {
        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if event.keyCode == KeyCode.escape, let window = event.window, dropTextFocus(in: window) {
                    return nil
                }
                if event.keyCode == KeyCode.space {
                    if let resp = event.window?.firstResponder, isTextEditor(resp) {
                        return event
                    }
                    onSpacebar()
                    return nil
                }
                return event
            }
        }
        if mouseMonitor == nil {
            mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                guard let window = event.window,
                      let resp = window.firstResponder,
                      isTextEditor(resp) else {
                    return event
                }
                let hit = window.contentView?.hitTest(event.locationInWindow)
                if !viewIsInsideTextEditor(hit) {
                    window.makeFirstResponder(nil)
                }
                return event
            }
        }
    }

    private func remove() {
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
        if let m = mouseMonitor { NSEvent.removeMonitor(m); mouseMonitor = nil }
    }

    /// Clears keyboard focus if a text field has it. Returns whether it did.
    @discardableResult
    private func dropTextFocus(in window: NSWindow) -> Bool {
        guard let resp = window.firstResponder, isTextEditor(resp) else { return false }
        window.makeFirstResponder(nil)
        return true
    }

    private func isTextEditor(_ responder: NSResponder) -> Bool {
        responder is NSText || responder is NSTextView
    }

    private func viewIsInsideTextEditor(_ view: NSView?) -> Bool {
        var v: NSView? = view
        while let cur = v {
            if isTextEditor(cur) { return true }
            v = cur.superview
        }
        return false
    }
}

extension View {
    /// Installs the app's global keyboard shortcuts and click-to-unfocus behaviour.
    func windowEventMonitors(onSpacebar: @escaping () -> Void) -> some View {
        modifier(WindowEventMonitors(onSpacebar: onSpacebar))
    }
}
