import Foundation
import Testing

import TimePhraseEngine

/// Proves the public phrase facade through a plain module import: time zones, seconds, unknown variants,
/// determinism, minute seeds and concurrency (requirements 2.1–2.5, 5.5, 6.5).
@Suite struct PhraseEngineTests {
    /// 2024-01-15T10:20:30Z, a winter date: Berlin is UTC+1, Los Angeles UTC−8.
    private static let winterMorning = Date(timeIntervalSince1970: 1_705_314_030)
    /// 2024-01-15T00:00:00Z, the start of the UTC day used for minute sampling.
    private static let utcMidnight = Date(timeIntervalSince1970: 1_705_276_800)
    /// Wall-clock minutes sampled across the day, including special cases and hour rollovers.
    private static let sampledMinutes = [0, 1, 3, 7, 12, 13, 22, 23, 25, 37, 45, 58, 59, 60, 359, 720, 721, 1003, 1439]

    private static func calendar(_ timeZoneIdentifier: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: timeZoneIdentifier))
        return calendar
    }

    private static func fixtureKey(minuteOfDay: Int) -> String {
        let hour = minuteOfDay / 60
        let minute = minuteOfDay % 60
        return "\(hour < 10 ? "0" : "")\(hour):\(minute < 10 ? "0" : "")\(minute)"
    }

    @Test func unknownVariantReportsTheUnknownVariantError() throws {
        let unknown = VariantID(rawValue: "xx")
        #expect(throws: PhraseError.unknownVariant(unknown)) {
            try PhraseEngine.phrase(
                for: Self.winterMorning,
                calendar: try Self.calendar("UTC"),
                variant: unknown,
                seed: 1
            )
        }
    }

    @Test func unknownVariantReportsTheErrorThroughTheGeneratorEntryPoint() throws {
        let unknown = VariantID(rawValue: "")
        var generator = SeededRandomNumberGenerator(seed: 1)
        let utc = try Self.calendar("UTC")
        #expect(throws: PhraseError.unknownVariant(unknown)) {
            try PhraseEngine.phrase(for: Self.winterMorning, calendar: utc, variant: unknown, using: &generator)
        }
    }

    @Test(arguments: VariantCatalog.all.map(\.id))
    func everyCatalogIdentifierYieldsAFixturePhrase(variant: VariantID) throws {
        let fixture = try ReferenceFixture.load(variant)
        let utc = try Self.calendar("UTC")
        for minuteOfDay in Self.sampledMinutes {
            let date = Self.utcMidnight.addingTimeInterval(Double(minuteOfDay * 60 + 30))
            let phrase = try PhraseEngine.phrase(for: date, calendar: utc, variant: variant, seed: 7)
            let expected = try #require(fixture.phrases[Self.fixtureKey(minuteOfDay: minuteOfDay)])
            #expect(!phrase.isEmpty)
            #expect(expected.contains(phrase), "\(variant) \(Self.fixtureKey(minuteOfDay: minuteOfDay)): \(phrase)")
        }
    }

    @Test(arguments: VariantCatalog.all.map(\.id))
    func sameInputsAndSeedGiveTheSamePhrase(variant: VariantID) throws {
        let berlin = try Self.calendar("Europe/Berlin")
        for seed: UInt64 in [0, 1, 42, .max] {
            let first = try PhraseEngine.phrase(for: Self.winterMorning, calendar: berlin, variant: variant, seed: seed)
            let second = try PhraseEngine.phrase(
                for: Self.winterMorning,
                calendar: berlin,
                variant: variant,
                seed: seed
            )
            var generator = SeededRandomNumberGenerator(seed: seed)
            let viaGenerator = try PhraseEngine.phrase(
                for: Self.winterMorning,
                calendar: berlin,
                variant: variant,
                using: &generator
            )
            #expect(first == second)
            #expect(first == viaGenerator)
        }
    }

    @Test func secondsWithinAMinuteDoNotChangeThePhrase() throws {
        let utc = try Self.calendar("UTC")
        let minuteStart = Date(timeIntervalSince1970: 1_705_314_000)
        let minuteEnd = minuteStart.addingTimeInterval(59.999)
        for seed: UInt64 in 0..<16 {
            let early = try PhraseEngine.phrase(for: minuteStart, calendar: utc, variant: .de2, seed: seed)
            let late = try PhraseEngine.phrase(for: minuteEnd, calendar: utc, variant: .de2, seed: seed)
            #expect(early == late)
        }
    }

    @Test func minuteSeedIsEqualWithinOneMinute() {
        let minuteStart = Date(timeIntervalSince1970: 1_705_314_000)
        #expect(PhraseEngine.minuteSeed(for: minuteStart) == 28_421_900)
        #expect(PhraseEngine.minuteSeed(for: minuteStart.addingTimeInterval(30)) == 28_421_900)
        #expect(PhraseEngine.minuteSeed(for: minuteStart.addingTimeInterval(59.999)) == 28_421_900)
    }

    @Test func minuteSeedIncrementsWithEveryMinute() {
        let minuteStart = Date(timeIntervalSince1970: 1_705_314_000)
        let seeds = (0..<5).map { PhraseEngine.minuteSeed(for: minuteStart.addingTimeInterval(Double($0) * 60)) }
        #expect(seeds == [28_421_900, 28_421_901, 28_421_902, 28_421_903, 28_421_904])
        #expect(Set(seeds).count == seeds.count)
    }

    @Test func minuteSeedRoundsDownBeforeNineteenSeventy() {
        #expect(PhraseEngine.minuteSeed(for: Date(timeIntervalSince1970: 0)) == 0)
        #expect(PhraseEngine.minuteSeed(for: Date(timeIntervalSince1970: 59.9)) == 0)
        #expect(PhraseEngine.minuteSeed(for: Date(timeIntervalSince1970: -0.5)) == UInt64(bitPattern: -1))
        #expect(PhraseEngine.minuteSeed(for: Date(timeIntervalSince1970: -60)) == UInt64(bitPattern: -1))
        #expect(PhraseEngine.minuteSeed(for: Date(timeIntervalSince1970: -60.5)) == UInt64(bitPattern: -2))
    }

    @Test func minuteSeedCountsAbsoluteMinutesIndependentOfTheTimeZone() throws {
        // 10:20 UTC is 11:20 in Berlin and 15:50 in Kolkata; the seed counts UTC minutes for all of them.
        for identifier in ["UTC", "Europe/Berlin", "Asia/Kolkata"] {
            let calendar = try Self.calendar(identifier)
            let components = calendar.dateComponents(in: calendar.timeZone, from: Self.winterMorning)
            let rebuilt = try #require(calendar.date(from: components))
            #expect(PhraseEngine.minuteSeed(for: rebuilt) == 28_421_900, "\(identifier)")
        }
    }

    @Test func nonUTCCalendarsYieldTheLocalTimePhrase() throws {
        let fixture = try ReferenceFixture.load(.de2)
        let cases: [(zone: String, key: String, hourWord: String)] = [
            ("UTC", "10:20", "zehn"),
            ("Europe/Berlin", "11:20", "elf"),
            ("America/Los_Angeles", "02:20", "zwei"),
        ]
        for testCase in cases {
            let calendar = try Self.calendar(testCase.zone)
            let expected = try #require(fixture.phrases[testCase.key])
            for seed: UInt64 in 0..<8 {
                let phrase = try PhraseEngine.phrase(
                    for: Self.winterMorning,
                    calendar: calendar,
                    variant: .de2,
                    seed: seed
                )
                #expect(expected.contains(phrase), "\(testCase.zone): \(phrase)")
                #expect(phrase.hasSuffix("nach \(testCase.hourWord)."), "\(testCase.zone): \(phrase)")
            }
        }
    }

    @Test func concurrentCallsWithIndependentGeneratorsReturnOnlyFixturePhrases() async throws {
        var fixtures: [VariantID: [String: [String]]] = [:]
        for info in VariantCatalog.all {
            fixtures[info.id] = try ReferenceFixture.load(info.id).phrases
        }
        let utc = try Self.calendar("UTC")
        let variants = VariantCatalog.all.map(\.id)
        let midnight = Self.utcMidnight

        let results = await withTaskGroup(of: [(VariantID, Int, String?)].self) { group in
            for (index, variant) in variants.enumerated() {
                for minuteOfDay in stride(from: index, to: 1440, by: 7) {
                    group.addTask {
                        var generator = SeededRandomNumberGenerator(seed: UInt64(minuteOfDay))
                        let date = midnight.addingTimeInterval(Double(minuteOfDay * 60))
                        let phrase = try? PhraseEngine.phrase(
                            for: date,
                            calendar: utc,
                            variant: variant,
                            using: &generator
                        )
                        return [(variant, minuteOfDay, phrase)]
                    }
                }
            }
            var collected: [(VariantID, Int, String?)] = []
            for await batch in group {
                collected.append(contentsOf: batch)
            }
            return collected
        }

        #expect(results.count == 1440)
        for (variant, minuteOfDay, phrase) in results {
            let key = Self.fixtureKey(minuteOfDay: minuteOfDay)
            let expected = fixtures[variant]?[key] ?? []
            #expect(phrase.map(expected.contains) == true, "\(variant) \(key): \(phrase ?? "<error>")")
        }
    }
}
