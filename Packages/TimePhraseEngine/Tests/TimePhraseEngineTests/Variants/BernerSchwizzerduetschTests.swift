import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the Berner Schwizzerdüütsch variant `de6` (requirements 3.4, 5.1, 5.2, 6.3).
@Suite struct BernerSchwizzerduetschTests {
    private let definition = VariantDefinition.bernerSchwizzerduetsch

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de6)
        #expect(definition.info.displayName == "Deutsch (German) - Berner Schwizzerdüütsch")
        #expect(definition.info.samplePhrase == "'S isch viertu vor zwöufi.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwentyTwo() {
        #expect(definition.rolloverThreshold == 22)
    }

    @Test func quarterPastNineIsAFixedPhrase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 9, minute: 15))

        #expect(phrases == ["Viertu ab Nüüni."])
    }

    @Test func fourOClockIsAFixedPhraseWithoutFinalPeriod() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 16, minute: 0))

        #expect(phrases == ["Zyt für Zvieri"])
    }

    @Test func noonIsZmittag() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 0))

        #expect(phrases == ["Zyt für Zmittag."])
    }

    @Test func commentedOutZnachtEntriesStayInactive() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 19, minute: 0))

        #expect(!phrases.contains("Zyt für Znacht."))
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de6).expectMatches(definition)
    }
}
