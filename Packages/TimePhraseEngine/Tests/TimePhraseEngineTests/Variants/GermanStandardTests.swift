import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the standard German variant `de2` (requirements 1.6, 3.4, 5.1, 6.3).
@Suite struct GermanStandardTests {
    private let definition = VariantDefinition.germanStandard

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de2)
        #expect(definition.info.displayName == "Deutsch (German)")
        #expect(definition.info.samplePhrase == "Es ist viertel vor zwölf.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwentyTwo() {
        #expect(definition.rolloverThreshold == 22)
    }

    @Test func quarterToUsesViertelVorWithTheNextHour() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 11, minute: 45))

        #expect(phrases.contains("Es ist viertel vor zwölf."))
    }

    @Test func twentyPastKeepsTheCurrentHour() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 9, minute: 22))

        #expect(phrases == ["Es ist circa zwanzig nach neun.", "Es ist etwa zwanzig nach neun."])
    }

    @Test func noonIsAFixedPhrase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 0))

        #expect(phrases == ["Es ist Mittag."])
    }

    @Test func midnightNeighbourhoodUsesFixedPhrases() {
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 23, minute: 59))
                == ["Es ist gleich Mitternacht."]
        )
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 0, minute: 2))
                == ["Es ist nach Mitternacht."]
        )
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de2).expectMatches(definition)
    }
}
