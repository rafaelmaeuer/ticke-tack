/// A variant's softening-word lists, one per fuzzy factor.
///
/// Order, repeated entries and empty entries are kept exactly, because each list position is equally likely.
struct PrepositionTable: Sendable, Equatable {
    /// The softening words used when the real minute lies slightly before the displayed minute.
    let before: [String]
    /// The softening words used when the real minute equals the displayed minute.
    let exact: [String]
    /// The softening words used when the real minute lies slightly after the displayed minute.
    let after: [String]

    /// Creates a softening-word table.
    ///
    /// - Parameters:
    ///   - before: The list for fuzzy factor −1.
    ///   - exact: The list for fuzzy factor 0.
    ///   - after: The list for fuzzy factor +1.
    init(before: [String], exact: [String], after: [String]) {
        self.before = before
        self.exact = exact
        self.after = after
    }

    /// The softening-word list for a fuzzy factor, unchanged.
    ///
    /// - Parameter factor: The fuzzy factor.
    /// - Returns: The list for `factor`, with order, duplicates and empty entries preserved.
    func words(for factor: FuzzyFactor) -> [String] {
        switch factor {
        case .before:
            before
        case .exact:
            exact
        case .after:
            after
        }
    }
}
