import CoreGraphics
import Testing

@testable import TickeTack

/// Verifies which screens get an overlay for a monitor selection (requirements 1.1, 3.2–3.4).
@MainActor
@Suite struct ScreenSelectionTests {
    private let builtIn = ScreenDescriptor.fake(id: 1, name: "Integriertes Display", isMain: true)
    private let external = ScreenDescriptor.fake(id: 2, name: "LG UltraFine")
    private let projector = ScreenDescriptor.fake(id: 3, name: "Beamer")

    @Test func allDisplaysSelectsEveryScreen() {
        let provider = FakeScreenProvider(screens: [builtIn, external, projector])
        #expect(ScreenSelection.targets(for: .allDisplays, in: provider.screens()) == [builtIn, external, projector])
    }

    @Test func aConnectedSingleDisplaySelectsOnlyThatScreen() {
        let provider = FakeScreenProvider(screens: [builtIn, external, projector])
        let selection = MonitorSelection.display(id: 2, name: "LG UltraFine")
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [external])
    }

    @Test func aSingleDisplayMatchesByIdentityNotByName() {
        let provider = FakeScreenProvider(screens: [builtIn, external])
        let selection = MonitorSelection.display(id: 2, name: "Old name")
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [external])
    }

    @Test func aMissingSingleDisplayFallsBackToTheMainScreen() {
        let provider = FakeScreenProvider(screens: [external, builtIn])
        let selection = MonitorSelection.display(id: 99, name: "Disconnected")
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [builtIn])
    }

    @Test func aMissingSingleDisplayFallsBackToTheFirstScreenWhenNoneIsMain() {
        let provider = FakeScreenProvider(screens: [external, projector])
        let selection = MonitorSelection.display(id: 99, name: "Disconnected")
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [external])
    }

    @Test func theSelectedDisplayIsUsedAgainAfterReconnecting() {
        let provider = FakeScreenProvider(screens: [builtIn])
        let selection = MonitorSelection.display(id: 2, name: "LG UltraFine")
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [builtIn])
        provider.connectedScreens = [builtIn, external]
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()) == [external])
    }

    @Test(arguments: [MonitorSelection.allDisplays, .display(id: 2, name: "LG UltraFine")])
    func noScreensSelectsNone(selection: MonitorSelection) {
        let provider = FakeScreenProvider()
        #expect(ScreenSelection.targets(for: selection, in: provider.screens()).isEmpty)
    }
}
