import AppKit
import SwiftUI

/// The content of the menu bar menu: "Einstellungen…" and "TickeTack beenden" (requirements 6.2, 6.3, 8.2).
///
/// Opening settings activates the app as well, because a menu-bar-only app is not active and its settings window
/// would otherwise open behind the frontmost app.
struct MenuBarMenu: View {
    @Environment(\.openSettings) private var openSettings

    private let activate: @MainActor () -> Void
    private let terminate: @MainActor () -> Void

    /// Creates the menu; tests inject `activate` and `terminate` instead of the real application calls.
    init(
        activate: @escaping @MainActor () -> Void = { NSApp.activate() },
        terminate: @escaping @MainActor () -> Void = { NSApp.terminate(nil) }
    ) {
        self.activate = activate
        self.terminate = terminate
    }

    /// Opens the settings window with `open`, then brings the app and the window to the front (requirement 6.3).
    func handleOpenSettings(using open: () -> Void) {
        open()
        activate()
    }

    /// Quits the app; the overlays go away with the process (requirement 6.4).
    func handleQuit() {
        terminate()
    }

    /// The menu items.
    var body: some View {
        Button("Einstellungen…") {
            handleOpenSettings { openSettings() }
        }
        .keyboardShortcut(",")
        Divider()
        Button("TickeTack beenden") {
            handleQuit()
        }
        .keyboardShortcut("q")
    }
}
