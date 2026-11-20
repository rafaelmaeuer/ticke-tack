/// The complete declarative data of one variant: vocabulary, softening words, fixed phrases and sentence rules.
struct VariantDefinition: Sendable {
    /// The catalog entry of the variant.
    let info: VariantInfo
    /// The minute after which the next hour is displayed (12 or 22 in the shipped variants).
    let rolloverThreshold: Int
    /// The hour words by 12-hour index, exactly 12 entries where index 0 is twelve.
    let hourWords: [String]
    /// The base minute expressions keyed by displayed minute 5 to 55.
    let minuteWords: [Int: String]
    /// Hour-dependent replacement tables for ``minuteWords``; the first override containing the hour index wins.
    let minuteWordOverrides: [MinuteWordOverride]
    /// The softening-word lists per fuzzy factor.
    let prepositions: PrepositionTable
    /// Fixed phrases keyed by the real wall-clock time; a match replaces the composed sentence.
    let specialCases: [WallClockTime: String]
    /// The sentence rules in priority order; the first matching rule wins and the last rule is unconditional.
    let templateRules: [TemplateRule]

    /// Creates a variant definition.
    ///
    /// - Parameters:
    ///   - info: The catalog entry of the variant.
    ///   - rolloverThreshold: The minute after which the next hour is displayed.
    ///   - hourWords: The 12 hour words, index 0 meaning twelve.
    ///   - minuteWords: The base minute expressions keyed by displayed minute.
    ///   - minuteWordOverrides: Hour-dependent minute tables, empty for most variants.
    ///   - prepositions: The softening-word lists per fuzzy factor.
    ///   - specialCases: Fixed phrases keyed by wall-clock time.
    ///   - templateRules: The ordered sentence rules.
    init(
        info: VariantInfo,
        rolloverThreshold: Int,
        hourWords: [String],
        minuteWords: [Int: String],
        minuteWordOverrides: [MinuteWordOverride] = [],
        prepositions: PrepositionTable,
        specialCases: [WallClockTime: String] = [:],
        templateRules: [TemplateRule]
    ) {
        self.info = info
        self.rolloverThreshold = rolloverThreshold
        self.hourWords = hourWords
        self.minuteWords = minuteWords
        self.minuteWordOverrides = minuteWordOverrides
        self.prepositions = prepositions
        self.specialCases = specialCases
        self.templateRules = templateRules
    }

    /// The fixed phrase for a wall-clock time, if the variant defines one.
    ///
    /// - Parameter time: The real wall-clock time.
    /// - Returns: The fixed phrase, or `nil` when the time has none.
    func specialCase(at time: WallClockTime) -> String? {
        specialCases[time]
    }

    /// The first template rule matching a fuzzy time.
    ///
    /// - Parameter time: The fuzzy time.
    /// - Returns: The first matching rule in ``templateRules`` order, or `nil` when none matches.
    func templateRule(for time: FuzzyTime) -> TemplateRule? {
        templateRules.first { $0.matches(time) }
    }

    /// The minute expression for a displayed minute and displayed hour.
    ///
    /// The first override whose hour indices contain `hourIndex` supplies the table; otherwise the base table does.
    ///
    /// - Parameters:
    ///   - displayedMinute: The displayed minute, 0 to 55.
    ///   - hourIndex: The displayed hour on a 12-hour scale, 0 to 11.
    /// - Returns: The minute expression, or `nil` when the table has no entry (always for minute 0).
    func minuteWord(forDisplayedMinute displayedMinute: Int, hourIndex: Int) -> String? {
        let override = minuteWordOverrides.first { $0.hourIndices.contains(hourIndex) }
        return (override?.minuteWords ?? minuteWords)[displayedMinute]
    }

    /// The hour word for a 12-hour index.
    ///
    /// - Parameter hourIndex: The displayed hour on a 12-hour scale, 0 to 11, where 0 means twelve.
    /// - Returns: The hour word, or `nil` when the index is outside ``hourWords``.
    func hourWord(forHourIndex hourIndex: Int) -> String? {
        guard hourWords.indices.contains(hourIndex) else {
            return nil
        }
        return hourWords[hourIndex]
    }
}
