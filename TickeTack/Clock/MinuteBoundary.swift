import Foundation

/// Pure minute arithmetic on absolute time (requirement 2.1).
///
/// Every supported time zone has a whole-minute offset, so absolute and wall-clock minute boundaries coincide and the
/// computation is independent of the time zone.
enum MinuteBoundary {
    /// Returns the start of the absolute minute containing `date`, with seconds and fractions dropped.
    static func startOfMinute(containing date: Date) -> Date {
        let seconds = (date.timeIntervalSince1970 / 60).rounded(.down) * 60
        return Date(timeIntervalSince1970: seconds)
    }

    /// Returns the first minute boundary strictly after `date`.
    static func nextBoundary(after date: Date) -> Date {
        return startOfMinute(containing: date).addingTimeInterval(60)
    }
}
