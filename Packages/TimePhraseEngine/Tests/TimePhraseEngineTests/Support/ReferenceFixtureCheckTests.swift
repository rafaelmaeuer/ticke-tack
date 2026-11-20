import Testing

@testable import TimePhraseEngine

/// Proves the shared definition-versus-fixture check reports every differing minute and nothing on agreement
/// (requirements 4.5, 7.1, 7.2).
@Suite struct ReferenceFixtureCheckTests {
    private static let constantPhrase = "Es ist Zeit."

    private static let hourWords = [
        "zwölf", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf",
    ]

    private static let syntheticFixture = ReferenceFixture(
        variant: "de2",
        phrases: Dictionary(uniqueKeysWithValues: ReferenceFixture.allMinutes.map { ($0.key, [constantPhrase]) })
    )

    private static let noonSpecialCase = [WallClockTime(hour: 12, minute: 0): "Es ist Mittag."]

    private static func definition(
        prepositions: PrepositionTable = PrepositionTable(before: [], exact: [], after: []),
        specialCases: [WallClockTime: String] = [:],
        template: String = "Es ist   Zeit."
    ) -> VariantDefinition {
        VariantDefinition(
            info: VariantInfo(id: .de2, displayName: "Sample", samplePhrase: constantPhrase),
            rolloverThreshold: 22,
            hourWords: hourWords,
            minuteWords: [5: "fünf nach"],
            prepositions: prepositions,
            specialCases: specialCases,
            templateRules: [TemplateRule(template: PhraseTemplate(template))]
        )
    }

    @Test func allMinutesCoverTheWholeDayInFixtureKeyFormat() throws {
        let minutes = ReferenceFixture.allMinutes

        #expect(minutes.count == 1440)
        #expect(Set(minutes.map(\.key)).count == 1440)
        #expect(minutes.first?.key == "00:00")
        #expect(minutes.last?.key == "23:59")
        let sample = try #require(minutes.first { $0.key == "07:05" })
        #expect(sample.time == WallClockTime(hour: 7, minute: 5))
    }

    @Test func matchingDefinitionReportsNothing() {
        let fixture = Self.syntheticFixture

        #expect(fixture.mismatches(against: Self.definition()).isEmpty)
        #expect(fixture.failureReport(against: Self.definition()) == nil)
    }

    @Test func wrongSpecialCaseIsReportedAtItsMinuteOnly() {
        let wrong = Self.definition(specialCases: Self.noonSpecialCase)

        let mismatches = Self.syntheticFixture.mismatches(against: wrong)

        #expect(
            mismatches == [
                FixtureMismatch(minute: "12:00", expected: ["Es ist Zeit."], actual: ["Es ist Mittag."])
            ]
        )
    }

    @Test func extraSofteningWordsAreReportedForEveryExactMinute() {
        let wrong = Self.definition(
            prepositions: PrepositionTable(before: [], exact: ["genau"], after: []),
            template: "Es ist {{ p }} Zeit."
        )

        let mismatches = Self.syntheticFixture.mismatches(against: wrong)

        #expect(mismatches.count == 288)
        #expect(mismatches.allSatisfy { $0.minute.hasSuffix("0") || $0.minute.hasSuffix("5") })
        #expect(
            mismatches.first
                == FixtureMismatch(
                    minute: "00:00",
                    expected: ["Es ist Zeit."],
                    actual: ["Es ist Zeit.", "Es ist genau Zeit."]
                )
        )
    }

    @Test func failureReportNamesVariantMinuteAndDifference() throws {
        let wrong = Self.definition(specialCases: Self.noonSpecialCase)

        let report = try #require(Self.syntheticFixture.failureReport(against: wrong))

        #expect(report.contains("de2"))
        #expect(report.contains("1 of 1440 minutes differ"))
        #expect(report.contains("12:00"))
        #expect(report.contains(#"missing ["Es ist Zeit."]"#))
        #expect(report.contains(#"unexpected ["Es ist Mittag."]"#))
    }

    @Test func missingFixtureMinuteIsReportedWithEmptyExpectation() {
        var phrases = Self.syntheticFixture.phrases
        phrases["23:59"] = nil
        let fixture = ReferenceFixture(variant: "de2", phrases: phrases)

        #expect(
            fixture.mismatches(against: Self.definition())
                == [FixtureMismatch(minute: "23:59", expected: [], actual: ["Es ist Zeit."])]
        )
    }

    @Test func fixtureOfAnotherVariantIsReported() throws {
        let fixture = ReferenceFixture(variant: "de7", phrases: Self.syntheticFixture.phrases)

        let report = try #require(fixture.failureReport(against: Self.definition()))

        #expect(report.contains("fixture de7"))
        #expect(report.contains("definition de2"))
    }

    @Test func recordsAnIssueForAWrongDefinition() {
        let wrong = Self.definition(specialCases: Self.noonSpecialCase)

        withKnownIssue {
            Self.syntheticFixture.expectMatches(wrong)
        } matching: { issue in
            issue.comments.contains { $0.rawValue.contains("12:00") }
        }
    }

    @Test func recordsNoIssueForAMatchingDefinition() {
        Self.syntheticFixture.expectMatches(Self.definition())
    }

    @Test func handBuiltDefinitionReproducesARealFixtureMinute() throws {
        let fixture = try ReferenceFixture.load(VariantID.de)
        let definition = VariantDefinition(
            info: VariantInfo(id: .de, displayName: "Sample", samplePhrase: "Es ist fünf nach zwölf."),
            rolloverThreshold: 12,
            hourWords: Self.hourWords,
            minuteWords: [5: "fünf nach"],
            prepositions: PrepositionTable(before: [], exact: ["genau", "exakt", "jetzt"], after: []),
            templateRules: [TemplateRule(template: PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}."))]
        )
        let minute = try #require(ReferenceFixture.allMinutes.first { $0.key == "00:05" })

        #expect(fixture.mismatches(against: definition, minutes: [minute]).isEmpty)
    }
}
