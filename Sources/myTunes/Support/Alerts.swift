import AppKit

/// Shows a modal "Move to Trash / Cancel" warning and runs `perform` only if the
/// user confirms. Used before deleting songs and folders.
@MainActor
func confirmTrash(title: String, info: String, perform: () -> Void) {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = info
    alert.alertStyle = .warning
    alert.addButton(withTitle: "Move to Trash")
    alert.addButton(withTitle: "Cancel")
    if alert.runModal() == .alertFirstButtonReturn {
        perform()
    }
}
