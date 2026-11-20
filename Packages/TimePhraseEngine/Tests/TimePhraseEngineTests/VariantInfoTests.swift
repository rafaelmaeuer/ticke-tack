import Testing

@testable import TimePhraseEngine

/// Proves ``VariantInfo`` keeps identifier, display name and sample phrase verbatim (requirement 6.3).
@Suite struct VariantInfoTests {
    @Test func keepsFieldsVerbatim() {
        let info = VariantInfo(
            id: .de7,
            displayName: "Deutsch (German) - Hessisch",
            samplePhrase: "Jezz isses väddel vor zwelf."
        )

        #expect(info.id == .de7)
        #expect(info.displayName == "Deutsch (German) - Hessisch")
        #expect(info.samplePhrase == "Jezz isses väddel vor zwelf.")
    }

    @Test func identifiableIDIsTheVariantID() {
        let info = VariantInfo(id: .de, displayName: "Deutsch (German)", samplePhrase: "Es ist dreiviertel zwölf.")

        let identity: VariantInfo.ID = info.id
        #expect(identity == VariantID.de)
    }

    @Test func entriesWithSameNameDifferBySample() {
        let regional = VariantInfo(id: .de, displayName: "Deutsch (German)", samplePhrase: "Es ist dreiviertel zwölf.")
        let standard = VariantInfo(id: .de2, displayName: "Deutsch (German)", samplePhrase: "Es ist viertel vor zwölf.")
        let copy = VariantInfo(id: .de, displayName: "Deutsch (German)", samplePhrase: "Es ist dreiviertel zwölf.")

        #expect(regional != standard)
        #expect(regional == copy)
        #expect(Set([regional, standard, copy]).count == 2)
    }
}
