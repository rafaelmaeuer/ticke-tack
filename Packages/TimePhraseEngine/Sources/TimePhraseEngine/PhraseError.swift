/// An error reported by the phrase engine.
public enum PhraseError: Error, Equatable, Sendable {
    /// The engine has no variant with the given identifier.
    case unknownVariant(VariantID)
}
