import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the Platt variant `de5` (requirements 3.4, 5.1, 5.3, 6.3).
@Suite struct PlattTests {
    private let definition = VariantDefinition.platt

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de5)
        #expect(definition.info.displayName == "Deutsch (German) - Platt")
        #expect(definition.info.samplePhrase == "Dat is viertel vör twölf.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwentyTwo() {
        #expect(definition.rolloverThreshold == 22)
    }

    @Test func exactListContainsOnlyTheEmptyWord() {
        #expect(definition.prepositions.exact == [""])
    }

    @Test(arguments: [
        (WallClockTime(hour: 0, minute: 25), "Dat is fief vör half een."),
        (WallClockTime(hour: 7, minute: 25), "Dat is fief vör half acht."),
        (WallClockTime(hour: 10, minute: 25), "Dat is fief vör half ölben."),
        (WallClockTime(hour: 1, minute: 25), "Dat is fief vör halwi twee."),
        (WallClockTime(hour: 14, minute: 25), "Dat is fief vör halwi dree."),
    ])
    func minuteTwentyFiveUsesHalfOnlyBeforeVowelHours(time: WallClockTime, expected: String) {
        #expect(PhraseComposer.possiblePhrases(definition, at: time) == [expected])
    }

    @Test func halfPastUsesTheHourDependentWord() {
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 19, minute: 30))
                == ["Dat is half acht."]
        )
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 5, minute: 30))
                == ["Dat is halwi süss."]
        )
    }

    @Test func onTheHourTemplateUsesKlock() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 15, minute: 0))

        #expect(phrases == ["Dat is Klock dree."])
    }

    @Test func midnightPhraseHasNoPeriod() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 0, minute: 0))

        #expect(phrases == ["Dat is genau Middernacht"])
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de5).expectMatches(definition)
    }
}
