import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the menu bar menu: it lays out with both items, the settings item calls the injected show action, and
/// quitting terminates (requirements 6.2, 6.3).
@MainActor struct MenuBarMenuTests {
    @Test func theHostedMenuContentLaysOut() {
        let menu = MenuBarMenu(openSettings: {}, terminate: {})
        let hostingView = NSHostingView(rootView: VStack { menu })
        hostingView.frame = CGRect(x: 0, y: 0, width: 240, height: 120)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func theSettingsItemCallsTheInjectedShowAction() {
        var calls: [String] = []
        let menu = MenuBarMenu(openSettings: { calls.append("open") }, terminate: { calls.append("terminate") })

        menu.handleOpenSettings()

        #expect(calls == ["open"])
    }

    @Test func quittingTerminatesTheApp() {
        var calls: [String] = []
        let menu = MenuBarMenu(openSettings: { calls.append("open") }, terminate: { calls.append("terminate") })

        menu.handleQuit()

        #expect(calls == ["terminate"])
    }
}
