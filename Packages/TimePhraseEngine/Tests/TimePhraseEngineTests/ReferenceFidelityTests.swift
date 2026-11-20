import Foundation
import Testing

@testable import TimePhraseEngine

/// End-to-end fidelity of every catalog variant against the captured output of the original app, for all 1440
/// minutes of the day, through the catalog and the public phrase facade (requirements 3.4, 4.5, 7.1–7.4).
///
/// Dates are built from a fixed UTC midnight and a fixed UTC calendar, and every random source is seeded from a
/// fixed range, so the suite reads no ambient clock, time zone or locale and gives the same result on every run.
@Suite struct ReferenceFidelityTests {
    /// 2024-01-15T00:00:00Z, the start of the UTC day whose minutes are checked.
    private static let utcMidnight = Date(timeIntervalSince1970: 1_705_276_800)
    /// Seeds whose facade phrases must cover every fixture phrase of a minute; all of them must be fixture phrases.
    private static let coverageSeeds: Range<UInt64> = 0..<256

    private static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    /// Lists every way the public facade disagrees with fixture phrases for one variant.
    ///
    /// For each minute, the facade is asked once per seed for the phrase at that UTC minute (30 seconds past, to
    /// prove seconds are ignored). A phrase outside the fixture set and a fixture phrase no seed produced are both
    /// findings.
    ///
    /// - Parameters:
    ///   - variant: The catalog identifier passed to the facade.
    ///   - phrases: The expected phrases keyed by `HH:mm`.
    ///   - minutes: The minutes to check; all 1440 by default.
    ///   - seeds: The seeds to draw with.
    /// - Returns: One line per finding, in minute order; empty when the facade matches the fixture.
    /// - Throws: ``PhraseError/unknownVariant(_:)`` when the facade does not know `variant`.
    static func facadeFindings(
        variant: VariantID,
        phrases: [String: [String]],
        minutes: [FixtureMinute] = ReferenceFixture.allMinutes,
        seeds: Range<UInt64> = coverageSeeds
    ) throws -> [String] {
        var findings: [String] = []
        for minute in minutes {
            let expected = Set(phrases[minute.key] ?? [])
            let minuteOfDay = minute.time.hour * 60 + minute.time.minute
            let date = utcMidnight.addingTimeInterval(Double(minuteOfDay * 60 + 30))
            var produced: Set<String> = []
            for seed in seeds {
                produced.insert(try PhraseEngine.phrase(for: date, calendar: utcCalendar, variant: variant, seed: seed))
            }
            let unexpected = produced.subtracting(expected).sorted()
            let uncovered = expected.subtracting(produced).sorted()
            if !unexpected.isEmpty {
                findings.append("\(minute.key): not in the fixture \(unexpected)")
            }
            if !uncovered.isEmpty {
                findings.append("\(minute.key): not produced by seeds \(seeds) \(uncovered)")
            }
        }
        return findings
    }

    @Test(arguments: VariantCatalog.all.map(\.id))
    func possiblePhrasesOfEveryMinuteEqualTheFixture(variant: VariantID) throws {
        let fixture = try ReferenceFixture.load(variant)
        let definition = try #require(VariantCatalog.definition(for: variant))

        #expect(fixture.variant == variant.rawValue)
        #expect(fixture.phrases.count == ReferenceFixture.allMinutes.count)
        fixture.expectMatches(definition)
    }

    @Test(arguments: VariantCatalog.all.map(\.id))
    func seededFacadePhrasesStayInAndCoverTheFixture(variant: VariantID) throws {
        let fixture = try ReferenceFixture.load(variant)

        let findings = try Self.facadeFindings(variant: variant, phrases: fixture.phrases)

        #expect(findings.isEmpty, Comment(rawValue: findings.joined(separator: "\n")))
    }

    @Test func facadeCheckReportsPhrasesOutsideTheFixtureAndUncoveredFixturePhrases() throws {
        var phrases = try ReferenceFixture.load(.de2).phrases
        phrases["10:20", default: []].append("Es ist nie.")
        phrases["12:00"] = ["Es ist Mittag?"]
        let minutes = ReferenceFixture.allMinutes.filter { ["10:20", "12:00", "15:30"].contains($0.key) }

        let findings = try Self.facadeFindings(variant: .de2, phrases: phrases, minutes: minutes)

        #expect(findings.contains { $0.hasPrefix("10:20") && $0.contains("Es ist nie.") })
        #expect(findings.contains { $0.hasPrefix("12:00") && $0.contains("Es ist Mittag.") })
        #expect(findings.contains { $0.hasPrefix("12:00") && $0.contains("Es ist Mittag?") })
        #expect(!findings.contains { $0.hasPrefix("15:30") })
    }

    @Test func facadeCheckPassesForTheUnchangedFixture() throws {
        let phrases = try ReferenceFixture.load(.de2).phrases
        let minutes = ReferenceFixture.allMinutes.filter { ["10:20", "12:00", "15:30"].contains($0.key) }

        #expect(try Self.facadeFindings(variant: .de2, phrases: phrases, minutes: minutes).isEmpty)
    }
}
