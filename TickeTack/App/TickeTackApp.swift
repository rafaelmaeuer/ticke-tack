import SwiftUI

/// Entry point of the menu-bar-only TickeTack app. The generated Info.plist sets `LSUIElement`, so the app shows
/// no Dock icon and no app menu bar; the menu bar item is its only visible surface (requirements 6.1, 6.5).
///
/// The settings window is an AppKit window owned by the coordinator, not a SwiftUI `Settings` scene. The scene
/// tolerates a missing coordinator: inside a unit-test host the label stays static and the menu is empty.
@main
struct TickeTackApp: App {
    /// Accessible title of the menu bar item.
    static let menuBarTitle = "TickeTack"

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// The menu bar item with its menu (requirements 6.1–6.3).
    var body: some Scene {
        MenuBarExtra(Self.menuBarTitle, systemImage: "text.bubble") {
            if appDelegate.coordinator != nil {
                MenuBarMenu()
            }
        }
    }
}
