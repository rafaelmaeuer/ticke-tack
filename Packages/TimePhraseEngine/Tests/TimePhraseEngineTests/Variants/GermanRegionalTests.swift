import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the regional German variant `de` (requirements 1.6, 3.4, 5.1, 6.3).
@Suite struct GermanRegionalTests {
    private let definition = VariantDefinition.germanRegional

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de)
        #expect(definition.info.displayName == "Deutsch (German)")
        #expect(definition.info.samplePhrase == "Es ist dreiviertel zwölf.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwelve() {
        #expect(definition.rolloverThreshold == 12)
    }

    @Test func quarterToUsesDreiviertelWithTheNextHour() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 11, minute: 45))

        #expect(phrases.contains("Es ist dreiviertel zwölf."))
        #expect(phrases.contains("Es ist genau dreiviertel zwölf."))
    }

    @Test func quarterPastUsesViertelWithTheNextHour() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 9, minute: 15))

        #expect(phrases.contains("Es ist viertel zehn."))
    }

    @Test func noonIsAFixedPhrase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 0))

        #expect(phrases == ["Es ist Mittag."])
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de).expectMatches(definition)
    }
}
