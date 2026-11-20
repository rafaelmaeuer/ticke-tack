/// Stable identifier of a phrase variant, equal to the original app's language code.
///
/// The raw value never changes between versions, so apps can persist it (for example in `UserDefaults`). The
/// initializer accepts any string; identifiers the engine does not know are reported when they are used, as
/// ``PhraseError/unknownVariant(_:)``. A `VariantID` encodes as a single string equal to ``rawValue``.
///
/// ```swift
/// let data = try JSONEncoder().encode(VariantID.de7)  // "de7"
/// ```
public struct VariantID: RawRepresentable, Hashable, Codable, Sendable, CustomStringConvertible {
    /// The original language code, for example `de2`.
    public let rawValue: String

    /// Creates an identifier from a language code without checking whether the engine knows it.
    ///
    /// - Parameter rawValue: The language code, for example `de5`.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// Decodes an identifier from a single string value.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when the value is not a single string.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        rawValue = try container.decode(String.self)
    }

    /// Encodes the identifier as a single string equal to ``rawValue``.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An encoding error from `encoder`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// The language code, identical to ``rawValue``.
    public var description: String {
        rawValue
    }

    /// German, regional (`de`).
    public static let de = VariantID(rawValue: "de")
    /// German, standard (`de2`).
    public static let de2 = VariantID(rawValue: "de2")
    /// Schwäbisch (`de3`).
    public static let de3 = VariantID(rawValue: "de3")
    /// Schwizzerdüütsch (`de4`).
    public static let de4 = VariantID(rawValue: "de4")
    /// Platt (`de5`).
    public static let de5 = VariantID(rawValue: "de5")
    /// Berner Schwizzerdüütsch (`de6`).
    public static let de6 = VariantID(rawValue: "de6")
    /// Hessisch (`de7`).
    public static let de7 = VariantID(rawValue: "de7")
}
