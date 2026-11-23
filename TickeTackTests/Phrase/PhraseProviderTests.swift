import Foundation
import Testing
import TimePhraseEngine

@testable import TickeTack

/// Verifies the phrase of the current minute with the real engine: per-minute seed, variant changes, the calendar's
/// time zone and the unknown-variant fallback (requirements 1.4, 1.10, 2.2, 2.5, 2.7).
@MainActor @Suite(.serialized) struct PhraseProviderTests {
    /// An exact minute boundary: 2026-11-26 12:34:00 UTC (13:34 in Berlin, 04:34 in Los Angeles).
    private static let minuteStart = Date(timeIntervalSince1970: 1_795_696_440)

    private let testDefaults: TestDefaults
    private let scheduler = FakeMinuteScheduler()
    private let currentTime = TimeBox(Self.minuteStart.addingTimeInterval(12.5))
    private let berlin: Calendar
    private let losAngeles: Calendar

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.PhraseProvider")
        berlin = try Self.gregorianCalendar(timeZone: "Europe/Berlin")
        losAngeles = try Self.gregorianCalendar(timeZone: "America/Los_Angeles")
    }

    private static func gregorianCalendar(timeZone identifier: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: identifier))
        return calendar
    }

    private func makeClock() -> MinuteClock {
        let time = currentTime
        let clock = MinuteClock(now: { time.date }, scheduler: scheduler)
        clock.start()
        return clock
    }

    private func makeSettings() -> SettingsStore {
        SettingsStore(defaults: testDefaults.defaults)
    }

    private func enginePhrase(
        at minute: Date = Self.minuteStart,
        calendar: Calendar,
        variant: VariantID
    ) throws -> String {
        try PhraseEngine.phrase(
            for: minute,
            calendar: calendar,
            variant: variant,
            seed: PhraseEngine.minuteSeed(for: minute)
        )
    }

    // MARK: Computation

    @Test func thePhraseEqualsTheEnginePhraseForTheMinuteVariantAndMinuteSeed() throws {
        let calendar = berlin
        let provider = PhraseProvider(clock: makeClock(), settings: makeSettings(), calendar: { calendar })
        #expect(provider.phrase == (try enginePhrase(calendar: berlin, variant: .de2)))
        #expect(!provider.phrase.isEmpty)
    }

    @Test func recomputingWithinTheMinuteKeepsThePhrase() throws {
        let calendar = berlin
        let clock = makeClock()
        let provider = PhraseProvider(clock: clock, settings: makeSettings(), calendar: { calendar })
        let first = provider.phrase
        for offset in [20.0, 40, 59.9] {
            currentTime.date = Self.minuteStart.addingTimeInterval(offset)
            clock.refresh()
            provider.recompute()
            #expect(provider.phrase == first)
        }
        #expect(first == (try enginePhrase(calendar: berlin, variant: .de2)))
    }

    @Test func berlinAndLosAngelesCalendarsGiveDifferentHourWords() throws {
        let clock = makeClock()
        let settings = makeSettings()
        let berlinCalendar = berlin
        let losAngelesCalendar = losAngeles
        let berlinProvider = PhraseProvider(clock: clock, settings: settings, calendar: { berlinCalendar })
        let losAngelesProvider = PhraseProvider(clock: clock, settings: settings, calendar: { losAngelesCalendar })
        #expect(berlinProvider.phrase == (try enginePhrase(calendar: berlin, variant: .de2)))
        #expect(losAngelesProvider.phrase == (try enginePhrase(calendar: losAngeles, variant: .de2)))
        #expect(berlinProvider.phrase != losAngelesProvider.phrase)
    }

    @Test func recomputeReadsTheCalendarAgainAfterATimeZoneChange() throws {
        let source = CalendarSource(berlin)
        let provider = PhraseProvider(clock: makeClock(), settings: makeSettings(), calendar: { source.read() })
        source.calendar = losAngeles
        provider.recompute()
        #expect(provider.phrase == (try enginePhrase(calendar: losAngeles, variant: .de2)))
    }

    // MARK: Automatic recomputation

    @Test func changingTheVariantToDe3ChangesThePhrase() async throws {
        let calendar = berlin
        let settings = makeSettings()
        let provider = PhraseProvider(clock: makeClock(), settings: settings, calendar: { calendar })
        let de2Phrase = try enginePhrase(calendar: berlin, variant: .de2)
        let de3Phrase = try enginePhrase(calendar: berlin, variant: .de3)
        try #require(de2Phrase != de3Phrase)
        #expect(provider.phrase == de2Phrase)

        settings.variant = .de3
        #expect(await waitUntil { provider.phrase == de3Phrase })
    }

    @Test func aNewCurrentMinuteRecomputesThePhrase() async throws {
        let calendar = berlin
        let clock = makeClock()
        let provider = PhraseProvider(clock: clock, settings: makeSettings(), calendar: { calendar })
        let laterMinute = Self.minuteStart.addingTimeInterval(30 * 60)
        let laterPhrase = try enginePhrase(at: laterMinute, calendar: berlin, variant: .de2)
        try #require(laterPhrase != provider.phrase)

        currentTime.date = laterMinute.addingTimeInterval(3)
        clock.refresh()
        #expect(await waitUntil { provider.phrase == laterPhrase })
    }

    @Test func aMinuteTickKeepsRecomputingAfterTheFirstChange() async throws {
        let calendar = berlin
        let clock = makeClock()
        let provider = PhraseProvider(clock: clock, settings: makeSettings(), calendar: { calendar })
        for step in 1...3 {
            let minute = Self.minuteStart.addingTimeInterval(Double(step) * 15 * 60)
            let expected = try enginePhrase(at: minute, calendar: berlin, variant: .de2)
            currentTime.date = minute.addingTimeInterval(0.05)
            scheduler.fire()
            #expect(await waitUntil { provider.phrase == expected })
        }
    }

    @Test func aTextStyleChangeDoesNotRecomputeThePhrase() async throws {
        let source = CalendarSource(berlin)
        let settings = makeSettings()
        let provider = PhraseProvider(clock: makeClock(), settings: settings, calendar: { source.read() })
        let readsAfterInit = source.readCount

        settings.textStyle.fontSize = 120
        settings.textStyle.placement = TextPlacement(x: 1, y: 1)
        await settle()
        #expect(source.readCount == readsAfterInit)

        // Control: the same wait does observe a variant change, so the check above is meaningful.
        settings.variant = .de3
        #expect(await waitUntil { source.readCount > readsAfterInit })
        #expect(provider.phrase == (try enginePhrase(calendar: berlin, variant: .de3)))
    }

    // MARK: Unknown variant

    @Test func anUnknownVariantSetWhileRunningResetsTheStoreToDe2AndGivesADe2Phrase() async throws {
        let calendar = berlin
        let settings = makeSettings()
        settings.variant = .de3
        let provider = PhraseProvider(clock: makeClock(), settings: settings, calendar: { calendar })
        let de2Phrase = try enginePhrase(calendar: berlin, variant: .de2)
        let de3Phrase = try enginePhrase(calendar: berlin, variant: .de3)
        #expect(provider.phrase == de3Phrase)

        let unknown = VariantID(rawValue: "xx-unknown")
        try #require(VariantCatalog.info(for: unknown) == nil)
        settings.variant = unknown
        #expect(await waitUntil { settings.variant == .de2 && provider.phrase == de2Phrase })
        #expect(testDefaults.defaults.string(forKey: "variant") == "de2")

        // The provider keeps following the variant after the fallback.
        settings.variant = .de3
        #expect(await waitUntil { provider.phrase == de3Phrase })
    }
}

/// A calendar supplier that counts how often the provider asks for the calendar, one read per computation.
@MainActor
private final class CalendarSource {
    var calendar: Calendar
    private(set) var readCount = 0

    init(_ calendar: Calendar) {
        self.calendar = calendar
    }

    func read() -> Calendar {
        readCount += 1
        return calendar
    }
}
