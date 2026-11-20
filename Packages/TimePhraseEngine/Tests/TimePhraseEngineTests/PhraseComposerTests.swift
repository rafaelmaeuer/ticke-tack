import Testing

@testable import TimePhraseEngine

/// Returns scripted values in order, then repeats the last one; used to steer `Int.random(in:using:)`.
///
/// `1` selects the first list index and `UInt64.max` the last one, without rejection redraws.
private struct ScriptedRandomNumberGenerator: RandomNumberGenerator {
    private var values: [UInt64]

    init(_ values: [UInt64]) {
        self.values = values
    }

    mutating func next() -> UInt64 {
        guard values.count > 1 else {
            return values.first ?? 1
        }
        return values.removeFirst()
    }
}

/// Proves resolution, softening-word choice, normalization and outcome enumeration of ``PhraseComposer``
/// (requirements 3.1, 3.2, 3.3, 3.5, 3.6, 4.1, 4.2, 4.4, 4.5).
@Suite struct PhraseComposerTests {
    private static let first: UInt64 = 1
    private static let last: UInt64 = .max

    private static let hourWords = [
        "zwölf", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf",
    ]

    private static let minuteWords: [Int: String] = [
        5: "fünf nach", 10: "zehn nach", 15: "viertel nach", 20: "zwanzig nach", 25: "fünf vor halb", 30: "halb",
        35: "fünf nach halb", 40: "zwanzig vor", 45: "viertel vor", 50: "zehn vor", 55: "fünf vor",
    ]

    private static let standardPrepositions = PrepositionTable(
        before: ["kurz vor", "", "kurz vor"],
        exact: ["genau", "genau", "etz"],
        after: ["kurz nach", "gleich nach"]
    )

    private static let onTheHour = PhraseTemplate("Es ist {{ p }} {{ h }} Uhr.")
    private static let regular = PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")

    private static let standardRules = [
        TemplateRule(displayedMinutes: [0], template: onTheHour),
        TemplateRule(template: regular),
    ]

    private static let hessianLikeRules = [
        TemplateRule(fuzzyFactors: [.after], template: PhraseTemplate("Es is erum {{ m }} {{ h }}.")),
        TemplateRule(fuzzyFactors: [.before], template: PhraseTemplate("Es is glaasch {{ m }} {{ h }}.")),
        TemplateRule(displayedMinutes: [20, 50], template: PhraseTemplate("Alleweil isses {{ m }} {{ h }}.")),
        TemplateRule(template: PhraseTemplate("Jezz isses {{ p }} {{ m }} {{ h }}.")),
    ]

    private static func definition(
        hourWords: [String] = hourWords,
        minuteWordOverrides: [MinuteWordOverride] = [],
        prepositions: PrepositionTable = standardPrepositions,
        specialCases: [WallClockTime: String] = [:],
        templateRules: [TemplateRule] = standardRules
    ) -> VariantDefinition {
        VariantDefinition(
            info: VariantInfo(id: .de2, displayName: "Sample", samplePhrase: "Es ist halb zwölf."),
            rolloverThreshold: 22,
            hourWords: hourWords,
            minuteWords: minuteWords,
            minuteWordOverrides: minuteWordOverrides,
            prepositions: prepositions,
            specialCases: specialCases,
            templateRules: templateRules
        )
    }

    private static func time(_ hour: Int, _ minute: Int) -> WallClockTime {
        WallClockTime(hour: hour, minute: minute)
    }

    private static func drawCount(_ definition: VariantDefinition, at time: WallClockTime) -> Int {
        var generator = CountingRandomNumberGenerator(wrapping: SeededRandomNumberGenerator(seed: 42))
        _ = PhraseComposer.phrase(definition, at: time, using: &generator)
        return generator.drawCount
    }

    private static func phrase(
        _ definition: VariantDefinition,
        at time: WallClockTime,
        scripted values: [UInt64]
    ) -> String {
        var generator = ScriptedRandomNumberGenerator(values)
        return PhraseComposer.phrase(definition, at: time, using: &generator)
    }

    // MARK: - Resolution (3.1, 3.2, 3.3)

    @Test func specialCaseWinsOverTemplate() {
        let definition = Self.definition(specialCases: [Self.time(12, 0): "Es ist Mittag."])

        #expect(PhraseComposer.resolve(definition, at: Self.time(12, 0)) == .fixed("Es ist Mittag."))
        #expect(Self.phrase(definition, at: Self.time(12, 0), scripted: [Self.first]) == "Es ist Mittag.")
        #expect(PhraseComposer.possiblePhrases(definition, at: Self.time(12, 0)) == ["Es ist Mittag."])
    }

    @Test func specialCaseUsesTheRealWallClockMinute() {
        let definition = Self.definition(specialCases: [Self.time(12, 0): "Es ist Mittag."])

        #expect(
            PhraseComposer.possiblePhrases(definition, at: Self.time(11, 59))
                == ["Es ist kurz vor zwölf Uhr.", "Es ist zwölf Uhr."]
        )
    }

    @Test func fixedPhraseIsReturnedUnchanged() {
        let definition = Self.definition(specialCases: [Self.time(9, 13): " Viertel  ab chueche"])

        #expect(Self.phrase(definition, at: Self.time(9, 13), scripted: [Self.first]) == " Viertel  ab chueche")
    }

    @Test func minuteZeroSelectsTheOnTheHourRule() {
        let resolved = PhraseComposer.resolve(Self.definition(), at: Self.time(15, 0))

        #expect(
            resolved
                == .composed(
                    template: Self.onTheHour,
                    minuteWords: "",
                    hourWord: "drei",
                    choice: .twoStage(["genau", "genau", "etz"])
                )
        )
    }

    @Test func otherMinutesSelectTheRegularRuleWithRollover() {
        let resolved = PhraseComposer.resolve(Self.definition(), at: Self.time(15, 28))

        #expect(
            resolved
                == .composed(
                    template: Self.regular,
                    minuteWords: "halb",
                    hourWord: "vier",
                    choice: .single(["kurz vor", "", "kurz vor"])
                )
        )
    }

    @Test(arguments: [1, 8, 11])
    func minuteWordOverrideAppliesToItsHours(hourIndex: Int) {
        let definition = Self.definition(
            minuteWordOverrides: [MinuteWordOverride(hourIndices: [1, 8, 11], minuteWords: [30: "half"])]
        )
        // Minute 32 lies past the rollover threshold 22, so the previous wall-clock hour displays `hourIndex`.
        let phrases = PhraseComposer.possiblePhrases(definition, at: Self.time(hourIndex - 1, 32))
        let hourWord = Self.hourWords[hourIndex]

        #expect(phrases == ["Es ist kurz nach half \(hourWord).", "Es ist gleich nach half \(hourWord)."])
    }

    @Test func missingWordsDegradeToEmptyTextWithoutTrapping() {
        let definition = Self.definition(
            hourWords: [],
            prepositions: PrepositionTable(before: [], exact: [], after: [])
        )

        #expect(Self.phrase(definition, at: Self.time(3, 31), scripted: [Self.first]) == "Es ist halb .")
        #expect(Self.phrase(definition, at: Self.time(3, 30), scripted: [Self.first]) == "Es ist halb .")
        #expect(PhraseComposer.possiblePhrases(definition, at: Self.time(3, 30)) == ["Es ist halb ."])
    }

    @Test func missingRuleDegradesToEmptyPhrase() {
        let definition = Self.definition(templateRules: [])

        #expect(PhraseComposer.possiblePhrases(definition, at: Self.time(3, 30)) == [""])
    }

    // MARK: - Normalization (3.5)

    @Test func emptySofteningWordLeavesNoDoubleSpace() {
        let definition = Self.definition(prepositions: PrepositionTable(before: [""], exact: [""], after: [""]))

        #expect(Self.phrase(definition, at: Self.time(15, 28), scripted: [Self.first]) == "Es ist halb vier.")
    }

    @Test func tabInTemplateCollapsesToOneSpace() {
        let definition = Self.definition(
            templateRules: [TemplateRule(template: PhraseTemplate("Jezz isses\t{{ p }}  {{ m }} {{ h }}. "))]
        )

        #expect(
            Self.phrase(definition, at: Self.time(15, 32), scripted: [Self.first]) == "Jezz isses kurz nach halb vier."
        )
    }

    @Test func normalizeWhitespaceCollapsesRunsAndTrims() {
        #expect(PhraseComposer.normalizeWhitespace("  Es \t ist\n\nhalb   vier. \t") == "Es ist halb vier.")
        #expect(PhraseComposer.normalizeWhitespace("Es ist halb vier.") == "Es ist halb vier.")
        #expect(PhraseComposer.normalizeWhitespace(" \t ") == "")
    }

    // MARK: - Softening-word choice (4.1, 4.2, 4.4)

    @Test func beforeAndAfterDrawOnceFromTheList() {
        let definition = Self.definition()

        #expect(Self.drawCount(definition, at: Self.time(15, 28)) == 1)
        #expect(Self.drawCount(definition, at: Self.time(15, 32)) == 1)
        #expect(Self.phrase(definition, at: Self.time(15, 32), scripted: [Self.first]) == "Es ist kurz nach halb vier.")
        #expect(
            Self.phrase(definition, at: Self.time(15, 32), scripted: [Self.last]) == "Es ist gleich nach halb vier."
        )
    }

    @Test func exactDrawsTwiceFirstFromTheListThenBetweenNoWordAndIt() {
        let definition = Self.definition()

        #expect(Self.drawCount(definition, at: Self.time(15, 30)) == 2)
        #expect(Self.drawCount(definition, at: Self.time(15, 0)) == 2)
        #expect(
            Self.phrase(definition, at: Self.time(15, 30), scripted: [Self.last, Self.last]) == "Es ist etz halb vier."
        )
        #expect(
            Self.phrase(definition, at: Self.time(15, 30), scripted: [Self.last, Self.first]) == "Es ist halb vier."
        )
        #expect(
            Self.phrase(definition, at: Self.time(15, 0), scripted: [Self.first, Self.last]) == "Es ist genau drei Uhr."
        )
    }

    @Test func fixedPhrasesDrawNothing() {
        let definition = Self.definition(specialCases: [Self.time(12, 0): "Es ist Mittag."])

        #expect(Self.drawCount(definition, at: Self.time(12, 0)) == 0)
    }

    @Test func templatesWithoutSofteningWordDrawNothing() {
        let definition = Self.definition(templateRules: Self.hessianLikeRules)

        #expect(Self.drawCount(definition, at: Self.time(15, 32)) == 0)
        #expect(Self.drawCount(definition, at: Self.time(15, 28)) == 0)
        #expect(Self.drawCount(definition, at: Self.time(15, 20)) == 0)
        #expect(Self.drawCount(definition, at: Self.time(15, 30)) == 2)
        #expect(
            Self.phrase(definition, at: Self.time(15, 20), scripted: [Self.last]) == "Alleweil isses zwanzig nach drei."
        )
    }

    // MARK: - Possible phrases (4.5)

    @Test func possiblePhrasesListEveryDistinctEntry() {
        let phrases = PhraseComposer.possiblePhrases(Self.definition(), at: Self.time(15, 28))

        #expect(phrases == ["Es ist kurz vor halb vier.", "Es ist halb vier."])
    }

    @Test func possiblePhrasesAddTheEmptyChoiceForExactTimes() {
        let phrases = PhraseComposer.possiblePhrases(Self.definition(), at: Self.time(15, 30))

        #expect(phrases == ["Es ist genau halb vier.", "Es ist etz halb vier.", "Es ist halb vier."])
    }

    @Test func possiblePhrasesWithoutSofteningWordHaveOneElement() {
        let phrases = PhraseComposer.possiblePhrases(
            Self.definition(templateRules: Self.hessianLikeRules),
            at: Self.time(15, 32)
        )

        #expect(phrases == ["Es is erum halb vier."])
    }

    // MARK: - Whole day (3.6, 4.5)

    @Test(arguments: [1, 7, 42])
    func everyMinuteYieldsANonEmptyPossiblePhrase(seed: UInt64) {
        for rules in [Self.standardRules, Self.hessianLikeRules] {
            let definition = Self.definition(
                specialCases: [Self.time(12, 0): "Es ist Mittag."],
                templateRules: rules
            )
            var generator = SeededRandomNumberGenerator(seed: seed)
            for hour in 0..<24 {
                for minute in 0..<60 {
                    let time = Self.time(hour, minute)
                    let phrase = PhraseComposer.phrase(definition, at: time, using: &generator)

                    #expect(!phrase.isEmpty)
                    #expect(PhraseComposer.possiblePhrases(definition, at: time).contains(phrase))
                }
            }
        }
    }
}
