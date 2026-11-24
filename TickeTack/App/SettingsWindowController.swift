import AppKit
import SwiftUI

/// Owns the AppKit settings window with the toolbar tabs Design, Sprache and Allgemein (requirements 6.3, 6.9, 8.1).
///
/// The SwiftUI `Settings` scene cannot be used: once the menu bar item is hidden, no SwiftUI view is alive to call
/// `openSettings`, and on macOS 27 `showSettingsWindow:` only logs a hint to use `SettingsLink` and opens nothing.
/// The window is created on the first ``show()`` and kept afterwards, so closing it keeps the selected tab.
@MainActor
final class SettingsWindowController {
    /// The settings window, or `nil` until the first ``show()``.
    private(set) var window: NSWindow?

    /// The content size every tab shares: the ideal size of the design tab, measured when the window is built.
    private(set) var contentSize: CGSize?

    private let settings: SettingsStore
    private let loginItem: LoginItemModel
    private let screenProvider: any ScreenProviding
    private let fontResolver: FontResolver
    private let activate: @MainActor () -> Void

    /// Creates the controller without opening a window.
    ///
    /// - Parameters:
    ///   - settings: The persisted user settings the tabs edit.
    ///   - loginItem: The launch-at-login state for the general tab.
    ///   - screenProvider: The source of the connected displays.
    ///   - fontResolver: Resolves the font families for the design tab.
    ///   - activate: Brings the app to the front; tests inject a recorder instead of the real call.
    init(
        settings: SettingsStore,
        loginItem: LoginItemModel,
        screenProvider: any ScreenProviding,
        fontResolver: FontResolver = FontResolver(),
        activate: @escaping @MainActor () -> Void = { NSApp.activate() }
    ) {
        self.settings = settings
        self.loginItem = loginItem
        self.screenProvider = screenProvider
        self.fontResolver = fontResolver
        self.activate = activate
    }

    /// Shows the settings window in front of other windows, creating it on the first call (requirements 6.3, 6.9).
    ///
    /// A menu-bar-only app is not active, so the app is activated as well; otherwise the window would open behind
    /// the frontmost app.
    func show() {
        let window = self.window ?? makeWindow()
        activate()
        window.makeKeyAndOrderFront(nil)
    }

    /// Builds the window, centers it and keeps it for later shows.
    private func makeWindow() -> NSWindow {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        let tabsWithSizes = SettingsView.tabs.map(makeTabViewItem(for:))
        let items = tabsWithSizes.map(\.item)
        // Every tab takes the size of the design tab, the first and tallest one, so switching tabs does not
        // resize the window; shorter tabs keep their content at the top.
        if let designSize = tabsWithSizes.first?.idealSize, designSize.width > 0, designSize.height > 0,
            designSize.height.isFinite
        {
            contentSize = designSize
            for item in items {
                item.viewController?.preferredContentSize = designSize
            }
        }
        for item in items {
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        // Without this, AppKit would release the window on close while the controller still refers to it.
        window.isReleasedWhenClosed = false
        window.title = SettingsView.windowTitle
        window.center()
        self.window = window
        return window
    }

    /// Hosts the SwiftUI content of `tab`; its size is fixed by ``makeWindow()`` instead of following the content.
    private func makeTabViewItem(for tab: SettingsTab) -> (item: NSTabViewItem, idealSize: CGSize) {
        let hosting = NSHostingController(
            rootView: SettingsView.content(
                for: tab,
                settings: settings,
                loginItem: loginItem,
                screenProvider: screenProvider,
                fontResolver: fontResolver
            )
        )
        // Measure the content the way a self-sizing tab would, then stop it from resizing the window: a form's
        // fitting size is only its minimum and its ideal size for an unbounded height is infinite.
        hosting.sizingOptions = .preferredContentSize
        hosting.view.layoutSubtreeIfNeeded()
        let idealSize = hosting.preferredContentSize
        hosting.sizingOptions = []
        // The tab view controller copies the selected child's title into the window title.
        hosting.title = tab.title
        let item = NSTabViewItem(viewController: hosting)
        item.label = tab.title
        item.image = NSImage(systemSymbolName: tab.systemImage, accessibilityDescription: tab.title)
        return (item, idealSize)
    }
}
