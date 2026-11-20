/// How the softening word of a composed sentence is chosen.
enum PrepositionChoice: Sendable, Equatable {
    /// The template has no `{{ p }}`; nothing is drawn from the random source.
    case none
    /// Fuzzy factor before or after: one uniform draw from the list.
    case single([String])
    /// Fuzzy factor exact: one uniform draw from the list, then one uniform draw between no word and that entry.
    case twoStage([String])
}

/// The outcome of resolving a wall-clock time against a variant, before any softening word is drawn.
enum ResolvedPhrase: Sendable, Equatable {
    /// A fixed phrase that replaces the composed sentence and is returned unchanged.
    case fixed(String)
    /// A sentence to render from a template, the minute expression, the hour word and the softening-word choice.
    case composed(template: PhraseTemplate, minuteWords: String, hourWord: String, choice: PrepositionChoice)
}

/// The original's `clock.toHtmlString` algorithm applied to a variant definition and a wall-clock time.
enum PhraseComposer {
    /// Resolves the fixed phrase, or the template and words of the sentence, for a wall-clock time.
    ///
    /// A special case for the real wall-clock time wins; otherwise the first matching template rule is used.
    /// Missing words or a missing rule degrade to empty text instead of trapping.
    ///
    /// - Parameters:
    ///   - definition: The variant definition.
    ///   - time: The real wall-clock time.
    /// - Returns: The resolved phrase; no randomness is involved.
    static func resolve(_ definition: VariantDefinition, at time: WallClockTime) -> ResolvedPhrase {
        if let fixed = definition.specialCase(at: time) {
            return .fixed(fixed)
        }
        let fuzzyTime = FuzzyTime(wallClock: time, rolloverThreshold: definition.rolloverThreshold)
        guard let rule = definition.templateRule(for: fuzzyTime) else {
            return .composed(template: PhraseTemplate(""), minuteWords: "", hourWord: "", choice: .none)
        }
        let minuteWords =
            definition.minuteWord(forDisplayedMinute: fuzzyTime.displayedMinute, hourIndex: fuzzyTime.hourIndex) ?? ""
        let hourWord = definition.hourWord(forHourIndex: fuzzyTime.hourIndex) ?? ""
        return .composed(
            template: rule.template,
            minuteWords: minuteWords,
            hourWord: hourWord,
            choice: choice(for: rule.template, factor: fuzzyTime.fuzzyFactor, prepositions: definition.prepositions)
        )
    }

    /// Composes the phrase for a wall-clock time.
    ///
    /// Draws 0 values from `generator` for fixed phrases and templates without `{{ p }}`, 1 for fuzzy factor
    /// before or after and 2 for exact.
    ///
    /// - Parameters:
    ///   - definition: The variant definition.
    ///   - time: The real wall-clock time.
    ///   - generator: The random source for the softening word.
    /// - Returns: The whitespace-normalized phrase, or the fixed phrase unchanged.
    static func phrase(
        _ definition: VariantDefinition,
        at time: WallClockTime,
        using generator: inout some RandomNumberGenerator
    ) -> String {
        switch resolve(definition, at: time) {
        case .fixed(let text):
            return text
        case .composed(let template, let minuteWords, let hourWord, let choice):
            let preposition = draw(choice, using: &generator)
            return render(template, preposition: preposition, minuteWords: minuteWords, hourWord: hourWord)
        }
    }

    /// All outcomes of ``phrase(_:at:using:)`` for this minute, independent of randomness.
    ///
    /// - Parameters:
    ///   - definition: The variant definition.
    ///   - time: The real wall-clock time.
    /// - Returns: Every phrase the composer can return for `time`.
    static func possiblePhrases(_ definition: VariantDefinition, at time: WallClockTime) -> Set<String> {
        switch resolve(definition, at: time) {
        case .fixed(let text):
            return [text]
        case .composed(let template, let minuteWords, let hourWord, let choice):
            let prepositions: Set<String> =
                switch choice {
                case .none:
                    [""]
                case .single(let words):
                    words.isEmpty ? [""] : Set(words)
                case .twoStage(let words):
                    Set(words).union([""])
                }
            return Set(
                prepositions.map {
                    render(template, preposition: $0, minuteWords: minuteWords, hourWord: hourWord)
                }
            )
        }
    }

    /// Collapses every run of whitespace, including tabs and newlines, to one space and trims both ends.
    ///
    /// - Parameter text: The rendered sentence.
    /// - Returns: The normalized sentence.
    static func normalizeWhitespace(_ text: String) -> String {
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The softening-word choice for a template and fuzzy factor; `.none` when the template has no `{{ p }}`.
    private static func choice(
        for template: PhraseTemplate,
        factor: FuzzyFactor,
        prepositions: PrepositionTable
    ) -> PrepositionChoice {
        guard template.containsPreposition else {
            return .none
        }
        let words = prepositions.words(for: factor)
        return factor == .exact ? .twoStage(words) : .single(words)
    }

    /// Draws the softening word like the original's `getPreposition`: `ff === 0 ? pickOne(['', p]) : p`.
    ///
    /// An empty list degrades to no word without drawing.
    private static func draw(_ choice: PrepositionChoice, using generator: inout some RandomNumberGenerator) -> String {
        switch choice {
        case .none:
            return ""
        case .single(let words):
            return pickOne(words, using: &generator) ?? ""
        case .twoStage(let words):
            guard let chosen = pickOne(words, using: &generator) else {
                return ""
            }
            return pickOne(["", chosen], using: &generator) ?? ""
        }
    }

    /// Picks one list entry with equal likelihood per position, drawing once; `nil` for an empty list.
    private static func pickOne(_ elements: [String], using generator: inout some RandomNumberGenerator) -> String? {
        guard !elements.isEmpty else {
            return nil
        }
        return elements[Int.random(in: 0..<elements.count, using: &generator)]
    }

    /// Renders a template with its words and normalizes the whitespace.
    private static func render(
        _ template: PhraseTemplate,
        preposition: String,
        minuteWords: String,
        hourWord: String
    ) -> String {
        normalizeWhitespace(template.render(preposition: preposition, minutes: minuteWords, hour: hourWord))
    }
}
