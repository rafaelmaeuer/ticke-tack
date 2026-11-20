import Foundation
import Testing

@testable import TimePhraseEngine

/// Captured output of the original app for one variant: every phrase it can show for each wall-clock minute.
struct ReferenceFixture: Decodable, Equatable {
    /// Failure to read a fixture from the test bundle.
    enum LoadError: Error, Equatable {
        /// No `Fixtures/<id>.json` resource exists in the test bundle.
        case missingResource(String)
    }

    /// Variant identifier the fixture was captured for, e.g. `de2`.
    let variant: String

    /// Sorted, unique phrases keyed by `HH:mm` for all 1440 minutes of the day.
    let phrases: [String: [String]]

    /// Loads the fixture of a variant from the bundled `Fixtures` resource directory.
    ///
    /// - Parameter variantID: Raw variant identifier, used as the fixture file name.
    /// - Returns: The decoded fixture.
    /// - Throws: ``LoadError/missingResource(_:)`` when the file is absent, or a decoding error.
    static func load(_ variantID: String) throws -> ReferenceFixture {
        guard
            let url = Bundle.module.url(forResource: variantID, withExtension: "json", subdirectory: "Fixtures")
        else {
            throw LoadError.missingResource(variantID)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ReferenceFixture.self, from: data)
    }

    /// Loads the fixture of a variant from the bundled `Fixtures` resource directory.
    ///
    /// - Parameter variantID: The variant whose raw value names the fixture file.
    /// - Returns: The decoded fixture.
    /// - Throws: ``LoadError/missingResource(_:)`` when the file is absent, or a decoding error.
    static func load(_ variantID: VariantID) throws -> ReferenceFixture {
        try load(variantID.rawValue)
    }
}

/// One wall-clock minute of the day together with its fixture key.
struct FixtureMinute: Sendable {
    /// The fixture key, formatted `HH:mm`.
    let key: String
    /// The wall-clock time the key stands for.
    let time: WallClockTime
}

/// A minute at which a variant definition and its fixture disagree.
struct FixtureMismatch: Equatable, Sendable, CustomStringConvertible {
    /// The fixture key of the minute, formatted `HH:mm`.
    let minute: String
    /// The sorted phrases of the fixture; empty when the fixture lacks the minute.
    let expected: [String]
    /// The sorted phrases the composer can produce from the definition.
    let actual: [String]

    /// One line naming the minute, the phrases only the fixture has and the phrases only the definition yields.
    var description: String {
        let missing = expected.filter { !actual.contains($0) }
        let unexpected = actual.filter { !expected.contains($0) }
        return "\(minute): missing \(missing), unexpected \(unexpected) (expected \(expected), actual \(actual))"
    }
}

extension ReferenceFixture {
    /// Every minute of the day from `00:00` to `23:59`, in order.
    static let allMinutes: [FixtureMinute] = (0..<24).flatMap { hour in
        (0..<60).map { minute in
            FixtureMinute(
                key: "\(twoDigits(hour)):\(twoDigits(minute))",
                time: WallClockTime(hour: hour, minute: minute)
            )
        }
    }

    /// Compares the composer's possible phrases of a definition with this fixture.
    ///
    /// - Parameters:
    ///   - definition: The variant definition under test.
    ///   - minutes: The minutes to compare; all 1440 by default.
    /// - Returns: Every minute whose phrase sets differ, in the order of `minutes`; empty when all agree.
    func mismatches(
        against definition: VariantDefinition,
        minutes: [FixtureMinute] = ReferenceFixture.allMinutes
    ) -> [FixtureMismatch] {
        minutes.compactMap { minute in
            let expected = Set(phrases[minute.key] ?? [])
            let actual = PhraseComposer.possiblePhrases(definition, at: minute.time)
            guard expected != actual else {
                return nil
            }
            return FixtureMismatch(minute: minute.key, expected: expected.sorted(), actual: actual.sorted())
        }
    }

    /// A readable report of every disagreement between a definition and this fixture over all 1440 minutes.
    ///
    /// - Parameter definition: The variant definition under test.
    /// - Returns: The report naming the variant and listing each differing minute, or `nil` when both agree.
    func failureReport(against definition: VariantDefinition) -> String? {
        let definitionID = definition.info.id.rawValue
        var lines: [String] = []
        if variant != definitionID {
            lines.append("fixture \(variant) does not belong to definition \(definitionID)")
        }
        let mismatches = mismatches(against: definition)
        if !mismatches.isEmpty {
            let count = ReferenceFixture.allMinutes.count
            lines.append("\(definitionID): \(mismatches.count) of \(count) minutes differ from the fixture")
            lines.append(contentsOf: mismatches.map { "  \($0)" })
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// Records one test issue listing every disagreement between a definition and this fixture, if any.
    ///
    /// - Parameters:
    ///   - definition: The variant definition under test.
    ///   - sourceLocation: The location the issue is attributed to; the caller's by default.
    func expectMatches(_ definition: VariantDefinition, sourceLocation: SourceLocation = #_sourceLocation) {
        if let report = failureReport(against: definition) {
            Issue.record(Comment(rawValue: report), sourceLocation: sourceLocation)
        }
    }

    /// Formats a clock component with a leading zero.
    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
