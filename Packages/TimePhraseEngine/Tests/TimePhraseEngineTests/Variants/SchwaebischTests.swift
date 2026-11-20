import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the Schwäbisch variant `de3` (requirements 1.6, 3.4, 4.3, 5.1, 6.3).
@Suite struct SchwaebischTests {
    private let definition = VariantDefinition.schwaebisch

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de3)
        #expect(definition.info.displayName == "Deutsch (German) - Schwäbisch")
        #expect(definition.info.samplePhrase == "'S isch etz dreifirdl zwelfe.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwelve() {
        #expect(definition.rolloverThreshold == 12)
    }

    @Test func exactListKeepsRepeatedEtzAndTheEmptyEntry() {
        #expect(definition.prepositions.exact == ["etz", "etz", "etz", ""])
    }

    @Test func exactTimeOffersEtzAndTheEmptyChoice() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 11, minute: 45))

        #expect(phrases == ["'s isch etz dreifirdl zwelfe.", "'s isch dreifirdl zwelfe."])
    }

    @Test func onTheHourTemplateHasNoUhr() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 15, minute: 0))

        #expect(phrases == ["'s isch etz drei.", "'s isch drei."])
    }

    @Test func noonIsAFixedPhrase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 0))

        #expect(phrases == ["'s isch Middag."])
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de3).expectMatches(definition)
    }
}
