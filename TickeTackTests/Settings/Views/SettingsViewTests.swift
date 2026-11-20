import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the hosted settings container: it lays out with all three tabs over isolated models (requirement 8.1).
@MainActor @Suite(.serialized) struct SettingsViewTests {
    private let testDefaults: TestDefaults

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.SettingsView")
    }

    private func makeView() -> SettingsView {
        SettingsView(
            settings: SettingsStore(defaults: testDefaults.defaults),
            loginItem: LoginItemModel(service: FakeLoginItemService()),
            screenProvider: FakeScreenProvider(
                screens: [.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)]
            )
        )
    }

    @Test func theHostedContainerLaysOutWithIsolatedModels() {
        let hostingView = NSHostingView(rootView: makeView())
        hostingView.frame = CGRect(x: 0, y: 0, width: SettingsView.width, height: 500)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func theContainerShowsDesignLanguageAndGeneralTabsInOrder() {
        #expect(SettingsView.tabs == [.design, .language, .general])
        #expect(SettingsView.tabs.map(\.title) == ["Design", "Sprache", "Allgemein"])
        #expect(SettingsView.tabs.map(\.systemImage) == ["textformat", "globe", "gearshape"])
    }

    @Test func theWindowTitleIsGerman() {
        #expect(SettingsView.windowTitle == "TickeTack Einstellungen")
    }
}
