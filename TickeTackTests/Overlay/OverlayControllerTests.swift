import AppKit
import Testing

@testable import TickeTack

/// Verifies that the overlay controller keeps exactly one visible overlay window per target screen
/// (requirements 1.1, 3.2–3.6, 6.4).
///
/// The tests use real overlay windows on fake screens. Every test tears the controller down before returning, so no
/// window it created stays open.
@MainActor @Suite(.serialized, .enabled(if: !NSScreen.screens.isEmpty, "Needs a connected display"))
struct OverlayControllerTests {
    private static let mainScreen = ScreenDescriptor.fake(id: 101, name: "Built-in", isMain: true)
    private static let externalScreen = ScreenDescriptor.fake(id: 102, name: "External")

    private let testDefaults: TestDefaults
    private let scheduler = FakeMinuteScheduler()
    private let center = NotificationCenter()
    private let sleeper = ManualSleeper()

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.OverlayController")
    }

    private func makeController(
        screens: FakeScreenProvider,
        settings: SettingsStore
    ) -> OverlayController {
        let minute = Date(timeIntervalSince1970: 1_795_696_440)
        let clock = MinuteClock(now: { minute }, scheduler: scheduler)
        clock.start()
        let calendar = Calendar(identifier: .gregorian)
        let phrase = PhraseProvider(clock: clock, settings: settings, calendar: { calendar })
        return OverlayController(
            screens: screens,
            settings: settings,
            phrase: phrase,
            fontResolver: FontResolver(),
            debouncer: Debouncer(delay: .milliseconds(500), sleep: sleeper.sleep),
            center: center
        )
    }

    /// Checks that each window is visible and covers the frame of the screen it is keyed by.
    private func expectVisibleWindows(
        of controller: OverlayController,
        on screens: [ScreenDescriptor],
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        #expect(controller.displayIDs == Set(screens.map(\.displayID)), sourceLocation: sourceLocation)
        for screen in screens {
            let window = controller.windows[screen.displayID]
            #expect(window?.isVisible == true, sourceLocation: sourceLocation)
            #expect(window?.frame == screen.frame, sourceLocation: sourceLocation)
        }
    }

    @Test func startingWithTwoScreensAndAllDisplaysShowsTwoWindows() {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider(screens: [Self.mainScreen, Self.externalScreen])
        let controller = makeController(screens: screens, settings: settings)
        defer { controller.tearDown() }

        controller.start()

        expectVisibleWindows(of: controller, on: [Self.mainScreen, Self.externalScreen])
    }

    @Test func selectionFallbackAndReconnectFollowTheSelectedDisplay() {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider(screens: [Self.mainScreen, Self.externalScreen])
        let controller = makeController(screens: screens, settings: settings)
        defer { controller.tearDown() }
        controller.start()
        let removedWindow = controller.windows[Self.mainScreen.displayID]

        settings.monitorSelection = .display(id: Self.externalScreen.displayID, name: Self.externalScreen.name)
        controller.reconcile()
        expectVisibleWindows(of: controller, on: [Self.externalScreen])
        #expect(removedWindow?.isVisible == false)

        screens.connectedScreens = [Self.mainScreen]
        controller.reconcile()
        expectVisibleWindows(of: controller, on: [Self.mainScreen])
        #expect(settings.monitorSelection == .display(id: Self.externalScreen.displayID, name: "External"))

        screens.connectedScreens = [Self.mainScreen, Self.externalScreen]
        controller.reconcile()
        expectVisibleWindows(of: controller, on: [Self.externalScreen])
    }

    @Test func aScreenWithNewGeometryKeepsItsWindowAndMovesIt() {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider(screens: [Self.mainScreen])
        let controller = makeController(screens: screens, settings: settings)
        defer { controller.tearDown() }
        controller.start()
        let window = controller.windows[Self.mainScreen.displayID]

        let resized = ScreenDescriptor(
            displayID: Self.mainScreen.displayID,
            name: Self.mainScreen.name,
            frame: CGRect(x: 202_000, y: 0, width: 1_024, height: 768),
            visibleFrame: CGRect(x: 202_000, y: 0, width: 1_024, height: 744),
            isMain: true
        )
        screens.connectedScreens = [resized]
        controller.reconcile()

        expectVisibleWindows(of: controller, on: [resized])
        #expect(controller.windows[resized.displayID] === window)
    }

    @Test func tearingDownLeavesNoWindows() {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider(screens: [Self.mainScreen, Self.externalScreen])
        let controller = makeController(screens: screens, settings: settings)
        controller.start()
        let windows = Array(controller.windows.values)
        #expect(windows.count == 2)

        controller.tearDown()

        #expect(controller.displayIDs.isEmpty)
        #expect(windows.allSatisfy { !$0.isVisible })
    }

    @Test func aBurstOfScreenChangesReconcilesOnceAfterTheDelay() async {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider()
        let controller = makeController(screens: screens, settings: settings)
        defer { controller.tearDown() }
        controller.start()
        #expect(controller.displayIDs.isEmpty)

        screens.connectedScreens = [Self.mainScreen]
        center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        #expect(await waitUntil { sleeper.startedCount == 1 })
        center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        #expect(await waitUntil { sleeper.startedCount == 2 && sleeper.waitingCount == 1 })
        #expect(controller.displayIDs.isEmpty)

        sleeper.elapse()
        #expect(await waitUntil { controller.displayIDs == [Self.mainScreen.displayID] })
    }

    @Test func screenChangesAfterTearDownAreIgnored() async {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let screens = FakeScreenProvider()
        let controller = makeController(screens: screens, settings: settings)
        controller.start()
        controller.tearDown()

        screens.connectedScreens = [Self.mainScreen]
        center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        await settle()

        #expect(sleeper.startedCount == 0)
        #expect(controller.displayIDs.isEmpty)
    }
}
