import Testing

import TimePhraseEngine

/// Proves the public variant catalog: order, identifiers, display names, sample phrases and lookup
/// (requirements 6.1, 6.2, 6.3, 6.4).
@Suite struct VariantCatalogTests {
    private static let expectedEntries: [(id: String, displayName: String, samplePhrase: String)] = [
        ("de", "Deutsch (German)", "Es ist dreiviertel zwölf."),
        ("de2", "Deutsch (German)", "Es ist viertel vor zwölf."),
        ("de7", "Deutsch (German) - Hessisch", "Jezz isses väddel vor zwelf."),
        ("de5", "Deutsch (German) - Platt", "Dat is viertel vör twölf."),
        ("de3", "Deutsch (German) - Schwäbisch", "'S isch etz dreifirdl zwelfe."),
        ("de4", "Deutsch (German) - Schwizzerdüütsch", "S'isch viertel vor zwölfi."),
        ("de6", "Deutsch (German) - Berner Schwizzerdüütsch", "'S isch viertu vor zwöufi."),
    ]

    @Test func listsAllSevenVariantsInTheOriginalOrder() {
        #expect(VariantCatalog.all.map(\.id.rawValue) == ["de", "de2", "de7", "de5", "de3", "de4", "de6"])
    }

    @Test func identifiersEqualThePublicConstants() {
        #expect(VariantCatalog.all.map(\.id) == [.de, .de2, .de7, .de5, .de3, .de4, .de6])
    }

    @Test func entriesCarryTheOriginalNamesAndSamples() {
        #expect(VariantCatalog.all.count == Self.expectedEntries.count)
        for (entry, expected) in zip(VariantCatalog.all, Self.expectedEntries) {
            #expect(entry.id.rawValue == expected.id)
            #expect(entry.displayName == expected.displayName)
            #expect(entry.samplePhrase == expected.samplePhrase)
        }
    }

    @Test func identifiersAreUnique() {
        #expect(Set(VariantCatalog.all.map(\.id)).count == VariantCatalog.all.count)
    }

    @Test(arguments: ["de", "de2", "de3", "de4", "de5", "de6", "de7"])
    func lookupReturnsTheEntryForAKnownIdentifier(rawValue: String) throws {
        let id = VariantID(rawValue: rawValue)

        let info = try #require(VariantCatalog.info(for: id))

        #expect(info.id == id)
        #expect(VariantCatalog.all.contains(info))
    }

    @Test(arguments: ["", "en", "DE", "de8", "de ", "de1"])
    func lookupReturnsNothingForAnUnknownIdentifier(rawValue: String) {
        #expect(VariantCatalog.info(for: VariantID(rawValue: rawValue)) == nil)
    }
}
