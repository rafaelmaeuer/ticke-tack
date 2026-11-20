/// A minute-expression table that replaces a variant's base table for some displayed hours.
///
/// Platt (`de5`) uses it for the vowel-initial hours one, eight and eleven.
struct MinuteWordOverride: Sendable, Equatable {
    /// The 12-hour indices (0 to 11, 0 meaning twelve) this table applies to.
    let hourIndices: Set<Int>
    /// The minute expressions keyed by displayed minute 5 to 55.
    let minuteWords: [Int: String]

    /// Creates a minute-word override.
    ///
    /// - Parameters:
    ///   - hourIndices: The 12-hour indices this table applies to.
    ///   - minuteWords: The minute expressions keyed by displayed minute.
    init(hourIndices: Set<Int>, minuteWords: [Int: String]) {
        self.hourIndices = hourIndices
        self.minuteWords = minuteWords
    }
}
