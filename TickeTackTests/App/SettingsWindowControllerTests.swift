import AppKit
import Testing

@testable import TickeTack

/// Verifies the AppKit settings window: it is created on the first show only, has three toolbar tabs with German
/// labels, is reused on later shows and activates the app on every show (requirements 6.3, 6.9, 8.1, 8.2).
///
/// Every test closes the window it opened.
@MainActor @Suite(.serialized, .enabled(if: !NSScreen.screens.isEmpty, "Needs a connected display"))
struct SettingsWindowControllerTests {
    private let testDefaults: TestDefaults

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.SettingsWindowController")
    }

    private func makeController(activate: @escaping @MainActor () -> Void = {}) -> SettingsWindowController {
        SettingsWindowController(
            settings: SettingsStore(defaults: testDefaults.defaults),
            loginItem: LoginItemModel(service: FakeLoginItemService()),
            screenProvider: FakeScreenProvider(
                screens: [.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)]
            ),
            activate: activate
        )
    }

    @Test func noWindowExistsBeforeTheFirstShow() {
        let controller = makeController()

        #expect(controller.window == nil)
    }

    @Test func showOpensAVisibleWindowWithThreeToolbarTabs() throws {
        let controller = makeController()
        controller.show()
        let window = try #require(controller.window)
        defer { window.close() }

        #expect(window.isVisible)
        #expect(!window.isReleasedWhenClosed)
        #expect(window.styleMask.contains(.titled))
        #expect(window.styleMask.contains(.closable))
        #expect(!window.styleMask.contains(.resizable))
        let tabs = try #require(window.contentViewController as? NSTabViewController)
        #expect(tabs.tabStyle == .toolbar)
        #expect(tabs.tabViewItems.map(\.label) == ["Design", "Sprache", "Allgemein"])
        #expect(tabs.tabViewItems.allSatisfy { $0.image != nil })
        #expect(tabs.tabViewItems.allSatisfy { $0.viewController != nil })
    }

    @Test func aSecondShowReusesTheWindowAndActivatesAgain() throws {
        var activations = 0
        let controller = makeController(activate: { activations += 1 })
        controller.show()
        let window = try #require(controller.window)
        defer { window.close() }
        #expect(activations == 1)

        window.close()
        #expect(!window.isVisible)
        controller.show()

        #expect(controller.window === window)
        #expect(window.isVisible)
        #expect(activations == 2)
    }

    @Test func everyTabKeepsTheSizeOfTheDesignTab() async throws {
        let controller = makeController()
        controller.show()
        let window = try #require(controller.window)
        defer { window.close() }
        let tabs = try #require(window.contentViewController as? NSTabViewController)
        let contentSize = try #require(controller.contentSize)

        var sizes: [CGSize] = []
        for index in tabs.tabViewItems.indices {
            tabs.selectedTabViewItemIndex = index
            // The tab switch animates the window frame; wait until it has settled.
            try await Task.sleep(for: .milliseconds(400))
            sizes.append(window.contentLayoutRect.size)
        }

        #expect(contentSize.height > 300)
        #expect(sizes.allSatisfy { abs($0.height - contentSize.height) < 1 && abs($0.width - contentSize.width) < 1 })
    }
}
