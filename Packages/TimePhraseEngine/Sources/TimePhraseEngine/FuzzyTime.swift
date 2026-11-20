/// The original's fuzzy time: displayed five-minute mark, fuzzy factor and 12-hour index of the displayed hour.
struct FuzzyTime: Hashable, Sendable {
    /// The displayed minute, one of 0, 5, …, 55.
    let displayedMinute: Int
    /// Whether the real minute lies before, on or after ``displayedMinute``.
    let fuzzyFactor: FuzzyFactor
    /// The displayed hour on a 12-hour scale, 0 to 11, where 0 means twelve.
    let hourIndex: Int

    /// Derives the fuzzy time from a wall-clock time.
    ///
    /// - Parameters:
    ///   - wallClock: The wall-clock hour and minute.
    ///   - rolloverThreshold: The minute after which the next hour is displayed (12 or 22 in the shipped variants).
    init(wallClock: WallClockTime, rolloverThreshold: Int) {
        let minute = wallClock.minute
        displayedMinute = ((minute + 2) / 5 * 5) % 60
        fuzzyFactor = FuzzyFactor(minute: minute)
        let displayedHour = minute > rolloverThreshold ? (wallClock.hour + 1) % 24 : wallClock.hour
        hourIndex = displayedHour % 12
    }
}
