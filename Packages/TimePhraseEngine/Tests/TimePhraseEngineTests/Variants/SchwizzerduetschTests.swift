import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the Schwizzerdüütsch variant `de4` (requirements 3.4, 5.1, 5.2, 6.3).
@Suite struct SchwizzerduetschTests {
    private let definition = VariantDefinition.schwizzerduetsch

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de4)
        #expect(definition.info.displayName == "Deutsch (German) - Schwizzerdüütsch")
        #expect(definition.info.samplePhrase == "S'isch viertel vor zwölfi.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwentyTwo() {
        #expect(definition.rolloverThreshold == 22)
    }

    @Test func quarterPastNineIsAFixedPhrase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 9, minute: 15))

        #expect(phrases == ["Viertel ab chueche."])
    }

    @Test func fourOClockIsAFixedPhraseWithoutFinalPeriod() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 16, minute: 0))

        #expect(phrases == ["Z'Vierizyt"])
    }

    @Test func noonHasNoSpecialCase() {
        let phrases = PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 0))

        #expect(phrases == ["S'isch genau zwölfi.", "S'isch Punkt zwölfi.", "S'isch zwölfi."])
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de4).expectMatches(definition)
    }
}
