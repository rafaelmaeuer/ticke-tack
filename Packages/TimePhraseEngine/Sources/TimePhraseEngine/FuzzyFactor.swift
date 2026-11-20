/// How far the real minute lies from the displayed five-minute mark.
///
/// Mirrors the original's fuzzy factor: `-1` slightly before, `0` exact, `+1` slightly after.
enum FuzzyFactor: Int, Hashable, Sendable, CaseIterable {
    /// The real minute is one or two minutes before the displayed minute.
    case before = -1
    /// The real minute equals the displayed minute.
    case exact = 0
    /// The real minute is one or two minutes after the displayed minute.
    case after = 1

    /// Creates the fuzzy factor for a wall-clock minute.
    ///
    /// - Parameter minute: The wall-clock minute, 0 to 59.
    init(minute: Int) {
        switch minute % 5 {
        case 1, 2:
            self = .after
        case 3, 4:
            self = .before
        default:
            self = .exact
        }
    }
}
