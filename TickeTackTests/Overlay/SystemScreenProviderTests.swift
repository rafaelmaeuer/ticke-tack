import AppKit
import Testing

@testable import TickeTack

/// Verifies the system screen provider against the real displays of the test host (requirements 3.1, 3.7).
@MainActor
@Suite struct SystemScreenProviderTests {
    @Test(.enabled(if: !NSScreen.screens.isEmpty, "Needs at least one connected display"))
    func returnsTheConnectedScreensWithStableIdentities() throws {
        let screens = SystemScreenProvider().screens()
        let first = try #require(screens.first)
        #expect(first.displayID != 0)
        #expect(!first.frame.isEmpty)
        #expect(screens.filter(\.isMain).count == 1)
        #expect(Set(screens.map(\.displayID)).count == screens.count)
        #expect(screens.allSatisfy { $0.frame.contains($0.visibleFrame) })
    }
}
