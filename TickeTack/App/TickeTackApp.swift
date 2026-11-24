import SwiftUI

/// Entry point of the menu-bar-only TickeTack app. The generated Info.plist sets `LSUIElement`, so the app shows
/// no Dock icon and no app menu bar; the menu bar item is its only visible surface (requirements 6.1, 6.5).
///
/// The settings window is an AppKit window owned by the coordinator, not a SwiftUI `Settings` scene. The scene
/// tolerates a missing coordinator: inside a unit-test host the label stays static, the menu is empty and the item
/// stays inserted.
@main
struct TickeTackApp: App {
    /// Accessible title of the menu bar item.
    static let menuBarTitle = "TickeTack"

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// The menu bar item with its menu (requirements 6.1–6.3); whether it is inserted follows the stored setting
    /// (requirements 6.7, 6.11).
    var body: some Scene {
        MenuBarExtra(Self.menuBarTitle, systemImage: "text.bubble", isInserted: menuBarItemInsertion) {
            if appDelegate.coordinator != nil {
                MenuBarMenu()
            }
        }
    }

    /// The insertion state of the menu bar item, bound to ``SettingsStore/isMenuBarItemShown``.
    ///
    /// When the user Command-drags the item out of the menu bar, the system sets the binding to `false`, which
    /// stores the item as hidden (requirement 6.11). Without a coordinator the item stays inserted.
    private var menuBarItemInsertion: Binding<Bool> {
        guard let settings = appDelegate.coordinator?.settings else {
            return .constant(true)
        }
        // Reading the property here, while the scene body is evaluated, registers the observation dependency, so a
        // change from the settings toggle re-evaluates the body; a read inside the binding's getter alone happens
        // outside that tracking.
        _ = settings.isMenuBarItemShown
        return Binding(
            get: { settings.isMenuBarItemShown },
            set: { newValue in
                settings.isMenuBarItemShown = newValue
            }
        )
    }
}
