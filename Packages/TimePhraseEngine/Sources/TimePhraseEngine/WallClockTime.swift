import Foundation

/// A wall-clock hour and minute, without seconds, as read in a specific calendar and time zone.
struct WallClockTime: Hashable, Sendable {
    /// The hour of the day, 0 to 23.
    let hour: Int
    /// The minute of the hour, 0 to 59.
    let minute: Int

    /// Creates a wall-clock time from explicit components, for example as a special-case key.
    ///
    /// - Parameters:
    ///   - hour: The hour of the day, 0 to 23.
    ///   - minute: The minute of the hour, 0 to 59.
    init(hour: Int, minute: Int) {
        assert((0..<24).contains(hour), "hour must be in 0...23")
        assert((0..<60).contains(minute), "minute must be in 0...59")
        self.hour = hour
        self.minute = minute
    }

    /// Reads the wall-clock hour and minute of `date` in `calendar` and its time zone.
    ///
    /// Seconds and smaller units are discarded. No ambient clock, calendar or time zone is read.
    ///
    /// - Parameters:
    ///   - date: The point in time.
    ///   - calendar: The calendar whose `timeZone` defines the wall clock.
    init(date: Date, calendar: Calendar) {
        let components = calendar.dateComponents(in: calendar.timeZone, from: date)
        self.init(hour: components.hour ?? 0, minute: components.minute ?? 0)
    }
}
