/// The variants the engine supports, with their stable identifiers, display names and sample phrases.
///
/// Use ``all`` to build a settings list and ``info(for:)`` to check a stored identifier. Every identifier listed
/// here is accepted for phrase requests.
///
/// ```swift
/// for variant in VariantCatalog.all {
///     print(variant.id, variant.displayName, variant.samplePhrase)
/// }
/// ```
public enum VariantCatalog {
    /// The registered definitions in the original's list order; catalog entries are derived from them.
    private static let definitions: [VariantDefinition] = [
        .germanRegional,
        .germanStandard,
        .hessisch,
        .platt,
        .schwaebisch,
        .schwizzerduetsch,
        .bernerSchwizzerduetsch,
    ]

    /// The definitions keyed by identifier; the first definition wins should an identifier repeat.
    private static let registry: [VariantID: VariantDefinition] = Dictionary(
        definitions.map { ($0.info.id, $0) },
        uniquingKeysWith: { first, _ in first }
    )

    /// All variants in the original's list order: `de`, `de2`, `de7`, `de5`, `de3`, `de4`, `de6`.
    public static let all: [VariantInfo] = definitions.map(\.info)

    /// The catalog entry for an identifier.
    ///
    /// - Parameter id: The variant identifier, for example a value restored from `UserDefaults`.
    /// - Returns: The matching entry, or `nil` when the engine does not know `id`.
    public static func info(for id: VariantID) -> VariantInfo? {
        registry[id]?.info
    }

    /// The complete definition for an identifier, used by the phrase facade.
    ///
    /// - Parameter id: The variant identifier.
    /// - Returns: The registered definition, or `nil` when the engine does not know `id`.
    static func definition(for id: VariantID) -> VariantDefinition? {
        registry[id]
    }
}
