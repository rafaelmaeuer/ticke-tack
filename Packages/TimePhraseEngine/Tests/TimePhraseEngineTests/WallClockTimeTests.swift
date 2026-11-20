import Foundation
import Testing

@testable import TimePhraseEngine

/// Proves ``WallClockTime`` reads hour and minute in the supplied calendar's time zone (requirements 1.8, 2.1).
@Suite struct WallClockTimeTests {
    private static func calendar(_ identifier: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: identifier))
        return calendar
    }

    /// Builds a date from UTC components so tests never depend on the machine's time zone.
    private static func utcDate(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        _ minute: Int,
        second: Int = 0,
        nanosecond: Int = 0
    ) throws -> Date {
        let components = DateComponents(
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second,
            nanosecond: nanosecond
        )
        return try #require(try calendar("UTC").date(from: components))
    }

    @Test(arguments: [
        (zone: "UTC", hour: 10),
        (zone: "Europe/Berlin", hour: 12),
        (zone: "America/Los_Angeles", hour: 3),
    ])
    func sameInstantGivesLocalHour(zone: String, hour: Int) throws {
        let date = try Self.utcDate(2024, 6, 15, 10, 30, second: 45)

        let time = WallClockTime(date: date, calendar: try Self.calendar(zone))

        #expect(time == WallClockTime(hour: hour, minute: 30))
    }

    @Test func secondsAndNanosecondsAreIgnored() throws {
        let date = try Self.utcDate(2024, 1, 10, 8, 14, second: 59, nanosecond: 999_000_000)

        let time = WallClockTime(date: date, calendar: try Self.calendar("UTC"))

        #expect(time == WallClockTime(hour: 8, minute: 14))
    }

    @Test(arguments: [
        (utcHour: 0, utcMinute: 59, localHour: 1, localMinute: 59),
        (utcHour: 1, utcMinute: 0, localHour: 3, localMinute: 0),
        (utcHour: 1, utcMinute: 30, localHour: 3, localMinute: 30),
    ])
    func berlinSpringForwardUsesLocalTime(utcHour: Int, utcMinute: Int, localHour: Int, localMinute: Int) throws {
        let date = try Self.utcDate(2024, 3, 31, utcHour, utcMinute)

        let time = WallClockTime(date: date, calendar: try Self.calendar("Europe/Berlin"))

        #expect(time == WallClockTime(hour: localHour, minute: localMinute))
    }

    @Test(arguments: [
        (utcHour: 0, utcMinute: 30, localHour: 2, localMinute: 30),
        (utcHour: 1, utcMinute: 30, localHour: 2, localMinute: 30),
        (utcHour: 2, utcMinute: 5, localHour: 3, localMinute: 5),
    ])
    func berlinFallBackUsesLocalTime(utcHour: Int, utcMinute: Int, localHour: Int, localMinute: Int) throws {
        let date = try Self.utcDate(2024, 10, 27, utcHour, utcMinute)

        let time = WallClockTime(date: date, calendar: try Self.calendar("Europe/Berlin"))

        #expect(time == WallClockTime(hour: localHour, minute: localMinute))
    }

    @Test func everyMinuteOfAUtcDayRoundTrips() throws {
        let calendar = try Self.calendar("UTC")
        let midnight = try Self.utcDate(2024, 2, 29, 0, 0)

        for offset in 0..<1440 {
            let time = WallClockTime(
                date: midnight.addingTimeInterval(TimeInterval(offset * 60 + 30)),
                calendar: calendar
            )
            #expect(time == WallClockTime(hour: offset / 60, minute: offset % 60))
        }
    }

    @Test func explicitComponentsAreStored() {
        let time = WallClockTime(hour: 23, minute: 59)

        #expect(time.hour == 23)
        #expect(time.minute == 59)
    }
}
