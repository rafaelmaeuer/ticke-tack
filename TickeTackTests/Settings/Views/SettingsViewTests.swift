import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the settings tabs: their order, German titles and symbols, and that each tab's content lays out over
/// isolated models (requirements 8.1, 8.2).
@MainActor @Suite(.serialized) struct SettingsViewTests {
    private let testDefaults: TestDefaults

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.SettingsView")
    }

    private func makeContent(for tab: SettingsTab) -> some View {
        SettingsView.content(
            for: tab,
            settings: SettingsStore(defaults: testDefaults.defaults),
            loginItem: LoginItemModel(service: FakeLoginItemService()),
            screenProvider: FakeScreenProvider(
                screens: [.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)]
            ),
            fontResolver: FontResolver()
        )
    }

    @Test(arguments: SettingsTab.allCases)
    func eachTabsContentLaysOutWithIsolatedModels(tab: SettingsTab) {
        let hostingView = NSHostingView(rootView: makeContent(for: tab))
        hostingView.frame = CGRect(x: 0, y: 0, width: SettingsView.width, height: 500)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width == SettingsView.width)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func theTabsAreDesignLanguageAndGeneralInOrder() {
        #expect(SettingsView.tabs == [.design, .language, .general])
        #expect(SettingsView.tabs.map(\.title) == ["Design", "Sprache", "Allgemein"])
        #expect(SettingsView.tabs.map(\.systemImage) == ["textformat", "globe", "gearshape"])
    }

    @Test func theWindowTitleIsGerman() {
        #expect(SettingsView.windowTitle == "TickeTack Einstellungen")
    }
}
