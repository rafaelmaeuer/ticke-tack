/// A sentence pattern together with the conditions under which a variant uses it.
///
/// A variant's rules are tried in order and the first matching rule wins; a constraint of `nil` matches any value.
struct TemplateRule: Sendable, Equatable {
    /// The displayed minutes this rule applies to, or `nil` for any displayed minute.
    let displayedMinutes: Set<Int>?
    /// The fuzzy factors this rule applies to, or `nil` for any fuzzy factor.
    let fuzzyFactors: Set<FuzzyFactor>?
    /// The sentence pattern used when this rule matches.
    let template: PhraseTemplate

    /// Creates a template rule.
    ///
    /// - Parameters:
    ///   - displayedMinutes: The displayed minutes this rule applies to, or `nil` for any.
    ///   - fuzzyFactors: The fuzzy factors this rule applies to, or `nil` for any.
    ///   - template: The sentence pattern used when this rule matches.
    init(displayedMinutes: Set<Int>? = nil, fuzzyFactors: Set<FuzzyFactor>? = nil, template: PhraseTemplate) {
        self.displayedMinutes = displayedMinutes
        self.fuzzyFactors = fuzzyFactors
        self.template = template
    }

    /// Whether this rule has no constraint and therefore matches every fuzzy time.
    var isUnconditional: Bool {
        displayedMinutes == nil && fuzzyFactors == nil
    }

    /// Whether every non-`nil` constraint of this rule holds for `time`.
    ///
    /// - Parameter time: The fuzzy time to test.
    /// - Returns: `true` when the displayed minute and the fuzzy factor satisfy the rule's constraints.
    func matches(_ time: FuzzyTime) -> Bool {
        if let displayedMinutes, !displayedMinutes.contains(time.displayedMinute) {
            return false
        }
        if let fuzzyFactors, !fuzzyFactors.contains(time.fuzzyFactor) {
            return false
        }
        return true
    }
}
