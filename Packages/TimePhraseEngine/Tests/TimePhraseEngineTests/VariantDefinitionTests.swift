import Testing

@testable import TimePhraseEngine

/// Proves the lookups of ``VariantDefinition`` on small hand-written definitions (requirements 1.6, 4.3, 5.2 to 5.4).
@Suite struct VariantDefinitionTests {
    private static let hourWords = [
        "zwölf", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf",
    ]

    private static let consonantMinutes: [Int: String] = [
        5: "fünf nach", 10: "zehn nach", 15: "viertel nach", 20: "zwanzig nach", 25: "halwi", 30: "halb",
        35: "fünf nach halb", 40: "zwanzig vor", 45: "viertel vor", 50: "zehn vor", 55: "fünf vor",
    ]

    private static let vowelMinutes: [Int: String] = consonantMinutes.merging([25: "half"]) { _, vowel in vowel }

    private static let onTheHour = PhraseTemplate("Es ist {{ p }} {{ h }} Uhr.")
    private static let regular = PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")

    private static func definition(
        rolloverThreshold: Int = 22,
        minuteWordOverrides: [MinuteWordOverride] = [],
        specialCases: [WallClockTime: String] = [:],
        templateRules: [TemplateRule]? = nil
    ) -> VariantDefinition {
        VariantDefinition(
            info: VariantInfo(id: .de2, displayName: "Sample", samplePhrase: "Es ist halb zwölf."),
            rolloverThreshold: rolloverThreshold,
            hourWords: hourWords,
            minuteWords: consonantMinutes,
            minuteWordOverrides: minuteWordOverrides,
            prepositions: PrepositionTable(
                before: ["kurz vor", ""],
                exact: ["genau", "", "genau"],
                after: ["kurz nach"]
            ),
            specialCases: specialCases,
            templateRules: templateRules ?? [
                TemplateRule(displayedMinutes: [0], template: onTheHour),
                TemplateRule(template: regular),
            ]
        )
    }

    @Test func storesAllParts() {
        let override = MinuteWordOverride(hourIndices: [1, 8, 11], minuteWords: Self.vowelMinutes)
        let definition = Self.definition(
            rolloverThreshold: 12,
            minuteWordOverrides: [override],
            specialCases: [WallClockTime(hour: 0, minute: 0): "Mitternacht"]
        )

        #expect(definition.info.id == .de2)
        #expect(definition.rolloverThreshold == 12)
        #expect(definition.hourWords.count == 12)
        #expect(definition.minuteWords == Self.consonantMinutes)
        #expect(definition.minuteWordOverrides == [override])
        #expect(definition.prepositions.words(for: .exact) == ["genau", "", "genau"])
        #expect(definition.templateRules.count == 2)
    }

    @Test(arguments: [1, 8, 11])
    func overrideAppliesToItsHourIndices(hourIndex: Int) {
        let definition = Self.definition(
            minuteWordOverrides: [MinuteWordOverride(hourIndices: [1, 8, 11], minuteWords: Self.vowelMinutes)]
        )

        #expect(definition.minuteWord(forDisplayedMinute: 25, hourIndex: hourIndex) == "half")
        #expect(definition.minuteWord(forDisplayedMinute: 30, hourIndex: hourIndex) == "halb")
    }

    @Test(arguments: [0, 2, 3, 4, 5, 6, 7, 9, 10])
    func baseTableAppliesToOtherHourIndices(hourIndex: Int) {
        let definition = Self.definition(
            minuteWordOverrides: [MinuteWordOverride(hourIndices: [1, 8, 11], minuteWords: Self.vowelMinutes)]
        )

        #expect(definition.minuteWord(forDisplayedMinute: 25, hourIndex: hourIndex) == "halwi")
    }

    @Test func firstOverrideContainingTheHourWins() {
        let definition = Self.definition(
            minuteWordOverrides: [
                MinuteWordOverride(hourIndices: [8], minuteWords: [25: "first"]),
                MinuteWordOverride(hourIndices: [1, 8], minuteWords: [25: "second"]),
            ]
        )

        #expect(definition.minuteWord(forDisplayedMinute: 25, hourIndex: 8) == "first")
        #expect(definition.minuteWord(forDisplayedMinute: 25, hourIndex: 1) == "second")
        #expect(definition.minuteWord(forDisplayedMinute: 25, hourIndex: 2) == "halwi")
    }

    @Test func minuteZeroHasNoMinuteWord() {
        #expect(Self.definition().minuteWord(forDisplayedMinute: 0, hourIndex: 3) == nil)
    }

    @Test func hourWordByIndexWithZeroMeaningTwelve() {
        let definition = Self.definition()

        #expect(definition.hourWord(forHourIndex: 0) == "zwölf")
        #expect(definition.hourWord(forHourIndex: 11) == "elf")
        #expect(definition.hourWord(forHourIndex: 12) == nil)
    }

    @Test func specialCasesMatchExactWallClockMinutesOfTheDay() {
        let definition = Self.definition(
            specialCases: [
                WallClockTime(hour: 9, minute: 13): "Viertel ab chueche.",
                WallClockTime(hour: 15, minute: 58): "Z'Vierizyt",
            ]
        )

        #expect(definition.specialCase(at: WallClockTime(hour: 9, minute: 13)) == "Viertel ab chueche.")
        #expect(definition.specialCase(at: WallClockTime(hour: 15, minute: 58)) == "Z'Vierizyt")
        #expect(definition.specialCase(at: WallClockTime(hour: 21, minute: 13)) == nil)
        #expect(definition.specialCase(at: WallClockTime(hour: 9, minute: 14)) == nil)
    }

    @Test func standardRulesPickOnTheHourOnlyForDisplayedMinuteZero() {
        let definition = Self.definition()
        let atHour = FuzzyTime(wallClock: WallClockTime(hour: 4, minute: 58), rolloverThreshold: 22)
        let afterHour = FuzzyTime(wallClock: WallClockTime(hour: 4, minute: 31), rolloverThreshold: 22)

        #expect(definition.templateRule(for: atHour)?.template == Self.onTheHour)
        #expect(definition.templateRule(for: afterHour)?.template == Self.regular)
    }

    @Test func templateRuleIsNilWhenNoRuleMatches() {
        let definition = Self.definition(
            templateRules: [TemplateRule(displayedMinutes: [0], template: Self.onTheHour)]
        )
        let time = FuzzyTime(wallClock: WallClockTime(hour: 4, minute: 30), rolloverThreshold: 22)

        #expect(definition.templateRule(for: time) == nil)
    }
}
