import AppKit
import SwiftUI

/// Entry point of the menu-bar-only TickeTack app. The generated Info.plist sets `LSUIElement`, so the app shows
/// no Dock icon and no app menu bar; the menu bar item is its only visible surface (requirement 6.5).
@main
struct TickeTackApp: App {
    /// Accessible title of the menu bar item.
    static let menuBarTitle = "TickeTack"

    /// The menu bar item; its menu content is completed by the app composition tasks.
    var body: some Scene {
        MenuBarExtra(Self.menuBarTitle, systemImage: "text.bubble") {
            Button("TickeTack beenden") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
