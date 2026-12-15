import SwiftUI
import AppKit

/// App-wide keyboard and mouse handling that SwiftUI can't express directly.
///
/// - **Space** toggles play/pause, unless a text field is being edited.
/// - **Esc** while editing a text field drops focus (and is swallowed).
/// - **Clicking** anywhere outside the focused text field drops its focus.
/// - At **launch**, AppKit auto-focuses the first text field (the search bar),
///   which would make Space type into it. That automatic focus is dropped once,
///   when the window first becomes key, so Space plays straight away.
///
/// Uses `NSEvent` local monitors, installed on appear and removed on disappear.
private struct WindowEventMonitors: ViewModifier {
    let onSpacebar: () -> Void

    @State private var keyMonitor: Any?
    @State private var mouseMonitor: Any?
    @State private var keyWindowObserver: NSObjectProtocol?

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
        if keyWindowObserver == nil {
            keyWindowObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
            ) { note in
                guard let window = note.object as? NSWindow else { return }
                // One-shot: later activations keep whatever focus the user chose.
                removeKeyWindowObserver()
                // Let AppKit/SwiftUI finish their own initial focus pass first.
                DispatchQueue.main.async { dropTextFocus(in: window) }
            }
            // The window may already be key by the time this view appears.
            DispatchQueue.main.async {
                guard keyWindowObserver != nil, let window = NSApp.keyWindow else { return }
                removeKeyWindowObserver()
                dropTextFocus(in: window)
            }
        }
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

    private func removeKeyWindowObserver() {
        if let o = keyWindowObserver { NotificationCenter.default.removeObserver(o); keyWindowObserver = nil }
    }

    private func remove() {
        removeKeyWindowObserver()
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
