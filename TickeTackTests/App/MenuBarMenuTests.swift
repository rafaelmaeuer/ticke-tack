import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the menu bar menu: it lays out with both items, opening settings activates the app after opening the
/// window, and quitting terminates (requirements 6.2, 6.3).
@MainActor struct MenuBarMenuTests {
    @Test func theHostedMenuContentLaysOut() {
        let menu = MenuBarMenu(activate: {}, terminate: {})
        let hostingView = NSHostingView(rootView: VStack { menu })
        hostingView.frame = CGRect(x: 0, y: 0, width: 240, height: 120)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func openingSettingsOpensTheWindowThenActivatesTheApp() {
        var calls: [String] = []
        let menu = MenuBarMenu(activate: { calls.append("activate") }, terminate: { calls.append("terminate") })

        menu.handleOpenSettings { calls.append("open") }

        #expect(calls == ["open", "activate"])
    }

    @Test func quittingTerminatesTheApp() {
        var calls: [String] = []
        let menu = MenuBarMenu(activate: { calls.append("activate") }, terminate: { calls.append("terminate") })

        menu.handleQuit()

        #expect(calls == ["terminate"])
    }
}
