import Foundation
import Testing

@testable import TickeTack

/// Verifies the pure minute arithmetic behind minute-accurate updates (requirement 2.1).
@Suite struct MinuteBoundaryTests {
    /// An exact minute boundary (12:34:00 UTC).
    private static let minuteStart = Date(timeIntervalSince1970: 1_795_696_440)

    @Test func startOfMinuteDropsSecondsAndFractions() {
        let date = Self.minuteStart.addingTimeInterval(59.999)
        #expect(MinuteBoundary.startOfMinute(containing: date) == Self.minuteStart)
    }

    @Test func startOfMinuteKeepsAnExactBoundary() {
        #expect(MinuteBoundary.startOfMinute(containing: Self.minuteStart) == Self.minuteStart)
    }

    @Test(arguments: [0.0, 0.001, 30, 59.9])
    func nextBoundaryIsTheFollowingMinute(offset: TimeInterval) {
        let date = Self.minuteStart.addingTimeInterval(offset)
        let next = MinuteBoundary.nextBoundary(after: date)
        #expect(next == Self.minuteStart.addingTimeInterval(60))
        #expect(next > date)
        #expect(next.timeIntervalSince(MinuteBoundary.startOfMinute(containing: date)) == 60)
    }
}
