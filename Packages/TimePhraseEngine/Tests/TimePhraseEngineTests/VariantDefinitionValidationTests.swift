import Testing

@testable import TimePhraseEngine

/// Proves every registered variant definition is structurally complete, so every minute of the day yields a
/// non-empty phrase without missing words or leftover placeholders (requirements 3.6, 5.1, 6.2, 6.5).
@Suite struct VariantDefinitionValidationTests {
    private static let registeredIDs: [VariantID] = [.de, .de2, .de7, .de5, .de3, .de4, .de6]
    private static let expectedMinuteKeys = Set(stride(from: 5, through: 55, by: 5))

    private static func definition(_ id: VariantID) throws -> VariantDefinition {
        try #require(VariantCatalog.definition(for: id), "no definition registered for \(id)")
    }

    @Test func everyCatalogEntryResolvesToItsDefinition() throws {
        #expect(VariantCatalog.all.map(\.id) == Self.registeredIDs)
        for info in VariantCatalog.all {
            let definition = try Self.definition(info.id)
            #expect(definition.info == info)
        }
    }

    @Test func unknownIdentifierHasNoDefinition() {
        #expect(VariantCatalog.definition(for: VariantID(rawValue: "xx")) == nil)
    }

    @Test(arguments: registeredIDs)
    func definitionIdentifierEqualsRegistryKey(id: VariantID) throws {
        #expect(try Self.definition(id).info.id == id)
    }

    @Test(arguments: registeredIDs)
    func hasTwelveNonEmptyHourWords(id: VariantID) throws {
        let definition = try Self.definition(id)

        #expect(definition.hourWords.count == 12)
        #expect(definition.hourWords.allSatisfy { !$0.isEmpty })
    }

    @Test(arguments: registeredIDs)
    func everyMinuteTableHasKeysFiveToFiftyFive(id: VariantID) throws {
        let definition = try Self.definition(id)

        #expect(Set(definition.minuteWords.keys) == Self.expectedMinuteKeys)
        #expect(definition.minuteWords.values.allSatisfy { !$0.isEmpty })
        for override in definition.minuteWordOverrides {
            #expect(Set(override.minuteWords.keys) == Self.expectedMinuteKeys)
            #expect(override.minuteWords.values.allSatisfy { !$0.isEmpty })
            #expect(override.hourIndices.allSatisfy { (0..<12).contains($0) })
        }
    }

    @Test(arguments: registeredIDs)
    func everyPrepositionListIsNonEmpty(id: VariantID) throws {
        let prepositions = try Self.definition(id).prepositions

        for factor in [FuzzyFactor.before, .exact, .after] {
            #expect(!prepositions.words(for: factor).isEmpty, "empty softening list for \(factor)")
        }
    }

    @Test(arguments: registeredIDs)
    func lastTemplateRuleIsUnconditional(id: VariantID) throws {
        let rules = try Self.definition(id).templateRules

        #expect(!rules.isEmpty)
        #expect(rules.last?.isUnconditional == true)
    }

    @Test(arguments: registeredIDs)
    func templatesLeaveNoPlaceholderBehind(id: VariantID) throws {
        let definition = try Self.definition(id)

        for rule in definition.templateRules {
            let rendered = rule.template.render(preposition: "p", minutes: "m", hour: "h")
            #expect(!rendered.contains("{{"), "leftover placeholder in \(rendered)")
            #expect(!rendered.contains("}}"), "leftover placeholder in \(rendered)")
        }
    }

    @Test(arguments: registeredIDs)
    func specialCasesAreValidAndNormalized(id: VariantID) throws {
        let definition = try Self.definition(id)

        for (time, text) in definition.specialCases {
            #expect((0..<24).contains(time.hour))
            #expect((0..<60).contains(time.minute))
            #expect(!text.isEmpty)
            #expect(text == PhraseComposer.normalizeWhitespace(text), "special case at \(time) is not normalized")
        }
    }
}
