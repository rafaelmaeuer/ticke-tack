import Testing

@testable import TimePhraseEngine

/// Proves that softening-word lists are returned per fuzzy factor unchanged (requirement 4.3).
@Suite struct PrepositionTableTests {
    @Test func returnsTheListForEachFactor() {
        let table = PrepositionTable(before: ["kurz vor"], exact: ["genau"], after: ["kurz nach"])

        #expect(table.words(for: .before) == ["kurz vor"])
        #expect(table.words(for: .exact) == ["genau"])
        #expect(table.words(for: .after) == ["kurz nach"])
    }

    @Test func keepsOrderDuplicatesAndEmptyEntries() {
        let table = PrepositionTable(
            before: ["glei", "", "glei", "fast"],
            exact: ["etz", "etz", "etz", ""],
            after: ["", "grad"]
        )

        #expect(table.words(for: .before) == ["glei", "", "glei", "fast"])
        #expect(table.words(for: .exact) == ["etz", "etz", "etz", ""])
        #expect(table.words(for: .after) == ["", "grad"])
    }

    @Test func keepsListContainingOnlyTheEmptyWord() {
        let table = PrepositionTable(before: ["glieks"], exact: [""], after: ["kört na"])

        #expect(table.words(for: .exact) == [""])
        #expect(table.words(for: .exact).count == 1)
    }
}
