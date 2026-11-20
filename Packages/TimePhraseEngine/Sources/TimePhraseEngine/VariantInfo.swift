/// One entry of the variant catalog, as shown in a settings list.
///
/// Display name and sample phrase are taken verbatim from the original app. Two entries may share a display name
/// (`de` and `de2`); their sample phrases tell them apart.
public struct VariantInfo: Hashable, Sendable, Identifiable {
    /// The stable identifier of the variant.
    public let id: VariantID

    /// The variant's name, for example `Deutsch (German) - Hessisch`.
    public let displayName: String

    /// A phrase showing the variant's style, for example `Jezz isses väddel vor zwelf.`.
    public let samplePhrase: String

    /// Creates a catalog entry.
    ///
    /// - Parameters:
    ///   - id: The stable identifier of the variant.
    ///   - displayName: The variant's name, verbatim from the original.
    ///   - samplePhrase: The variant's sample phrase, verbatim from the original.
    init(id: VariantID, displayName: String, samplePhrase: String) {
        self.id = id
        self.displayName = displayName
        self.samplePhrase = samplePhrase
    }
}
