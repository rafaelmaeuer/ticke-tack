import Testing

@testable import TimePhraseEngine

/// Proves rule matching with absent and present constraints and first-match-wins order (requirement 5.4).
@Suite struct TemplateRuleTests {
    /// Hessisch-shaped rule order with six rules, using short marker templates.
    private static let hessischShapedRules: [TemplateRule] = [
        TemplateRule(displayedMinutes: [0], fuzzyFactors: [.exact], template: PhraseTemplate("exact-hour")),
        TemplateRule(displayedMinutes: [0], template: PhraseTemplate("hour")),
        TemplateRule(fuzzyFactors: [.after], template: PhraseTemplate("erum")),
        TemplateRule(fuzzyFactors: [.before], template: PhraseTemplate("glaasch")),
        TemplateRule(displayedMinutes: [20, 50], template: PhraseTemplate("alleweil")),
        TemplateRule(template: PhraseTemplate("jezz")),
    ]

    private static func fuzzyTime(minute: Int) -> FuzzyTime {
        FuzzyTime(wallClock: WallClockTime(hour: 10, minute: minute), rolloverThreshold: 22)
    }

    @Test(arguments: 0..<60)
    func ruleWithoutConstraintsMatchesEveryMinute(minute: Int) {
        let rule = TemplateRule(template: PhraseTemplate("any"))

        #expect(rule.isUnconditional)
        #expect(rule.matches(Self.fuzzyTime(minute: minute)))
    }

    @Test func displayedMinuteConstraintAloneIgnoresFactor() {
        let rule = TemplateRule(displayedMinutes: [0], template: PhraseTemplate("hour"))

        #expect(!rule.isUnconditional)
        #expect(rule.matches(Self.fuzzyTime(minute: 0)))
        #expect(rule.matches(Self.fuzzyTime(minute: 2)))
        #expect(rule.matches(Self.fuzzyTime(minute: 58)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 5)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 3)))
    }

    @Test func factorConstraintAloneIgnoresDisplayedMinute() {
        let rule = TemplateRule(fuzzyFactors: [.before], template: PhraseTemplate("glaasch"))

        #expect(rule.matches(Self.fuzzyTime(minute: 3)))
        #expect(rule.matches(Self.fuzzyTime(minute: 59)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 1)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 20)))
    }

    @Test func bothConstraintsMustHold() {
        let rule = TemplateRule(displayedMinutes: [0], fuzzyFactors: [.exact], template: PhraseTemplate("exact-hour"))

        #expect(rule.matches(Self.fuzzyTime(minute: 0)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 1)))
        #expect(!rule.matches(Self.fuzzyTime(minute: 5)))
    }

    @Test func emptyConstraintSetMatchesNothing() {
        let rule = TemplateRule(displayedMinutes: [], template: PhraseTemplate("never"))

        #expect(!rule.matches(Self.fuzzyTime(minute: 0)))
    }

    @Test(
        arguments: [
            (0, "exact-hour"), (1, "hour"), (58, "hour"), (3, "glaasch"), (6, "erum"), (20, "alleweil"),
            (21, "erum"), (18, "glaasch"), (50, "alleweil"), (25, "jezz"), (5, "jezz"),
        ]
    )
    func firstMatchingRuleWins(minute: Int, expectedMarker: String) {
        let selected = Self.hessischShapedRules.first { $0.matches(Self.fuzzyTime(minute: minute)) }

        #expect(selected?.template == PhraseTemplate(expectedMarker))
    }
}
