import Testing

@testable import TimePhraseEngine

/// Spot checks and full-day fidelity of the Hessisch variant `de7` (requirements 3.4, 4.4, 5.1, 5.4, 6.3).
@Suite struct HessischTests {
    private let definition = VariantDefinition.hessisch

    private static func drawCount(_ definition: VariantDefinition, at time: WallClockTime) -> Int {
        var generator = CountingRandomNumberGenerator(wrapping: SeededRandomNumberGenerator(seed: 7))
        _ = PhraseComposer.phrase(definition, at: time, using: &generator)
        return generator.drawCount
    }

    @Test func catalogEntryMatchesTheOriginalLanguageList() {
        #expect(definition.info.id == .de7)
        #expect(definition.info.displayName == "Deutsch (German) - Hessisch")
        #expect(definition.info.samplePhrase == "Jezz isses väddel vor zwelf.")
    }

    @Test func rollsOverToTheNextHourAfterMinuteTwentyTwo() {
        #expect(definition.rolloverThreshold == 22)
    }

    @Test func hasSixOrderedTemplateRulesEndingUnconditionally() {
        #expect(definition.templateRules.count == 6)
        #expect(definition.templateRules.last?.isUnconditional == true)
    }

    @Test func exactOnTheHourTemplateKeepsTheTabAndSchlach() {
        #expect(definition.templateRules.first?.template == PhraseTemplate("S´iss\t schlach {{ h }} Uhr."))
    }

    @Test(arguments: [
        (WallClockTime(hour: 15, minute: 0), ["S´iss schlach drai Uhr."]),
        (WallClockTime(hour: 15, minute: 1), ["S´iss drai Uhr."]),
        (WallClockTime(hour: 14, minute: 58), ["S´iss glaasch drai Uhr."]),
        (WallClockTime(hour: 15, minute: 3), ["Glaasch isses finf no drai."]),
        (WallClockTime(hour: 15, minute: 6), ["Jezz isses finf no drai erum."]),
        (WallClockTime(hour: 15, minute: 20), ["Alleweil isses zwannsisch eno drai."]),
        (WallClockTime(hour: 15, minute: 50), ["Alleweil isses zeje vor vier."]),
        (
            WallClockTime(hour: 15, minute: 25),
            ["Jezz isses finf vor halb vier.", "Jezz isses grad finf vor halb vier."]
        ),
    ])
    func templateChoiceFollowsTheRuleOrder(time: WallClockTime, expected: [String]) {
        #expect(PhraseComposer.possiblePhrases(definition, at: time) == Set(expected))
    }

    @Test(arguments: [
        WallClockTime(hour: 15, minute: 6),
        WallClockTime(hour: 15, minute: 3),
        WallClockTime(hour: 15, minute: 20),
        WallClockTime(hour: 15, minute: 0),
    ])
    func templatesWithoutSofteningWordDrawNothing(time: WallClockTime) {
        #expect(Self.drawCount(definition, at: time) == 0)
    }

    @Test func jezzTemplateAtAnExactTimeDrawsTwice() {
        #expect(Self.drawCount(definition, at: WallClockTime(hour: 15, minute: 25)) == 2)
    }

    @Test func specialCasesDifferPerMinute() {
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 0, minute: 58)) == ["S´iss glaach oons."]
        )
        #expect(
            PhraseComposer.possiblePhrases(definition, at: WallClockTime(hour: 12, minute: 59)) == ["Glei isses oons."]
        )
    }

    @Test func everyMinuteMatchesTheReferenceFixture() throws {
        try ReferenceFixture.load(.de7).expectMatches(definition)
    }
}
