import AppKit
import SwiftUI

/// The content of the menu bar menu: "Einstellungen…" and "TickeTack beenden" (requirements 6.2, 6.3, 8.2).
///
/// The settings item calls the coordinator directly instead of SwiftUI's `openSettings`, because the settings
/// window is an AppKit window that must also open while the menu bar item is hidden.
struct MenuBarMenu: View {
    private let openSettings: @MainActor () -> Void
    private let terminate: @MainActor () -> Void

    /// Creates the menu; tests inject `openSettings` and `terminate` instead of the real application calls.
    init(
        openSettings: @escaping @MainActor () -> Void = { AppDelegate.shared?.coordinator?.showSettings() },
        terminate: @escaping @MainActor () -> Void = { NSApp.terminate(nil) }
    ) {
        self.openSettings = openSettings
        self.terminate = terminate
    }

    /// Opens the settings window in front of other windows (requirement 6.3).
    func handleOpenSettings() {
        openSettings()
    }

    /// Quits the app; the overlays go away with the process (requirement 6.4).
    func handleQuit() {
        terminate()
    }

    /// The menu items.
    var body: some View {
        Button("Einstellungen…") {
            handleOpenSettings()
        }
        .keyboardShortcut(",")
        Divider()
        Button("TickeTack beenden") {
            handleQuit()
        }
        .keyboardShortcut("q")
    }
}
