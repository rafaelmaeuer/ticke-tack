import AppKit
import Testing
import TimePhraseEngine

@testable import TickeTack

/// Verifies the coordinator's wiring: settings changes and system time events reach the overlays and the phrase
/// (requirements 1.1, 1.4, 2.3–2.7, 3.8, 8.5).
///
/// Each coordinator is built from isolated defaults, fakes and private notification centers. Observation-driven
/// effects arrive in a later main-actor task, so the tests await them. Every test stops its coordinator, which closes
/// the windows it created.
@MainActor @Suite(.serialized, .enabled(if: !NSScreen.screens.isEmpty, "Needs a connected display"))
struct SettingsPropagationTests {
    /// An exact minute boundary: 2026-11-26 12:34:00 UTC (13:34 in Berlin, 04:34 in Los Angeles).
    private static let minuteStart = Date(timeIntervalSince1970: 1_795_696_440)
    private static let mainScreen = ScreenDescriptor.fake(id: 201, name: "Built-in", isMain: true)
    private static let externalScreen = ScreenDescriptor.fake(id: 202, name: "External")

    private let testDefaults: TestDefaults
    private let scheduler = FakeMinuteScheduler()
    private let currentTime = TimeBox(Self.minuteStart.addingTimeInterval(12.5))
    private let center = NotificationCenter()
    private let workspaceCenter = NotificationCenter()
    private let screens = FakeScreenProvider(screens: [Self.mainScreen, Self.externalScreen])
    private let berlin: Calendar
    private let losAngeles: Calendar
    private let calendarSource: CalendarBox

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.SettingsPropagation")
        berlin = try Self.gregorianCalendar(timeZone: "Europe/Berlin")
        losAngeles = try Self.gregorianCalendar(timeZone: "America/Los_Angeles")
        calendarSource = CalendarBox(berlin)
    }

    private static func gregorianCalendar(timeZone identifier: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: identifier))
        return calendar
    }

    private func makeCoordinator() -> AppCoordinator {
        let time = currentTime
        let source = calendarSource
        return AppCoordinator(
            defaults: testDefaults.defaults,
            scheduler: scheduler,
            now: { time.date },
            calendar: { source.calendar },
            screens: screens,
            loginService: FakeLoginItemService(),
            notificationCenter: center,
            workspaceCenter: workspaceCenter,
            debounceDelay: .milliseconds(500)
        )
    }

    private func enginePhrase(at minute: Date, calendar: Calendar, variant: VariantID) throws -> String {
        try PhraseEngine.phrase(
            for: minute,
            calendar: calendar,
            variant: variant,
            seed: PhraseEngine.minuteSeed(for: minute)
        )
    }

    @Test func startShowsOverlaysForTheStoredSelectionAndStopRemovesThem() {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }

        coordinator.start()

        #expect(coordinator.overlay.displayIDs == [Self.mainScreen.displayID, Self.externalScreen.displayID])
        #expect(scheduler.hasPendingSchedule)
        coordinator.stop()
        #expect(coordinator.overlay.displayIDs.isEmpty)
        #expect(!scheduler.hasPendingSchedule)
    }

    @Test func changingTheMonitorSelectionReconcilesTheOverlays() async {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()

        coordinator.settings.monitorSelection = .display(
            id: Self.externalScreen.displayID,
            name: Self.externalScreen.name
        )
        #expect(await waitUntil { coordinator.overlay.displayIDs == [Self.externalScreen.displayID] })

        coordinator.settings.monitorSelection = .allDisplays
        #expect(
            await waitUntil {
                coordinator.overlay.displayIDs == [Self.mainScreen.displayID, Self.externalScreen.displayID]
            }
        )
    }

    @Test func changingTheVariantUpdatesThePhrase() async throws {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()
        let de3Phrase = try enginePhrase(at: Self.minuteStart, calendar: berlin, variant: .de3)
        try #require(coordinator.phrase.phrase != de3Phrase)

        coordinator.settings.variant = .de3

        #expect(await waitUntil { coordinator.phrase.phrase == de3Phrase })
    }

    @Test func aTimeZoneChangeRefreshesTheClockAndRecomputesThePhrase() async throws {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()
        let laterMinute = Self.minuteStart.addingTimeInterval(3 * 3_600)
        let expected = try enginePhrase(at: laterMinute, calendar: losAngeles, variant: .de2)
        try #require(coordinator.phrase.phrase != expected)

        currentTime.date = laterMinute.addingTimeInterval(5)
        calendarSource.calendar = losAngeles
        center.post(name: .NSSystemTimeZoneDidChange, object: nil)

        #expect(await waitUntil { coordinator.clock.currentMinute == laterMinute })
        #expect(await waitUntil { coordinator.phrase.phrase == expected })
    }

    @Test func aTimeZoneChangeWithinTheSameMinuteRecomputesThePhrase() async throws {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()
        let expected = try enginePhrase(at: Self.minuteStart, calendar: losAngeles, variant: .de2)
        try #require(coordinator.phrase.phrase != expected)

        calendarSource.calendar = losAngeles
        center.post(name: .NSSystemTimeZoneDidChange, object: nil)

        #expect(await waitUntil { coordinator.phrase.phrase == expected })
    }

    @Test func aWakeRefreshesTheClock() async {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()
        let laterMinute = Self.minuteStart.addingTimeInterval(2 * 3_600)

        currentTime.date = laterMinute.addingTimeInterval(30)
        workspaceCenter.post(name: NSWorkspace.didWakeNotification, object: nil)

        #expect(await waitUntil { coordinator.clock.currentMinute == laterMinute })
    }

    @Test func aLocaleChangeRecomputesThePhrase() async throws {
        let coordinator = makeCoordinator()
        defer { coordinator.stop() }
        coordinator.start()
        let expected = try enginePhrase(at: Self.minuteStart, calendar: losAngeles, variant: .de2)

        calendarSource.calendar = losAngeles
        center.post(name: NSLocale.currentLocaleDidChangeNotification, object: nil)

        #expect(await waitUntil { coordinator.phrase.phrase == expected })
    }

    @Test func eventsAfterStopAreIgnored() async {
        let coordinator = makeCoordinator()
        coordinator.start()
        coordinator.stop()
        let laterMinute = Self.minuteStart.addingTimeInterval(3_600)

        currentTime.date = laterMinute
        center.post(name: .NSSystemClockDidChange, object: nil)
        coordinator.settings.monitorSelection = .display(
            id: Self.externalScreen.displayID,
            name: Self.externalScreen.name
        )
        await settle()

        #expect(coordinator.clock.currentMinute == Self.minuteStart)
        #expect(coordinator.overlay.displayIDs.isEmpty)
    }
}

/// A calendar the test swaps to simulate a system time zone change.
@MainActor
private final class CalendarBox {
    var calendar: Calendar

    init(_ calendar: Calendar) {
        self.calendar = calendar
    }
}
