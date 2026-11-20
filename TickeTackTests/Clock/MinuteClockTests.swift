import Foundation
import Observation
import Testing

@testable import TickeTack

/// Verifies minute ticking, refresh after clock jumps and single pending schedules (requirements 2.1, 2.2, 2.4, 2.8).
@MainActor @Suite struct MinuteClockTests {
    /// An exact minute boundary (12:34:00 UTC).
    private static let minuteStart = Date(timeIntervalSince1970: 1_795_696_440)

    private let scheduler = FakeMinuteScheduler()
    private let currentTime = TimeBox(Self.minuteStart.addingTimeInterval(12.5))

    private func makeClock() -> MinuteClock {
        let time = currentTime
        return MinuteClock(now: { time.date }, scheduler: scheduler)
    }

    @Test func startSchedulesTheNextBoundary() {
        let clock = makeClock()
        clock.start()
        #expect(clock.currentMinute == Self.minuteStart)
        #expect(scheduler.pendingDate == Self.minuteStart.addingTimeInterval(60))
    }

    @Test func firingTheTickAdvancesTheCurrentMinuteAndReschedules() {
        let clock = makeClock()
        clock.start()
        currentTime.date = Self.minuteStart.addingTimeInterval(60.05)
        scheduler.fire()
        #expect(clock.currentMinute == Self.minuteStart.addingTimeInterval(60))
        #expect(scheduler.pendingDate == Self.minuteStart.addingTimeInterval(120))
    }

    @Test func refreshAfterAClockJumpSetsTheNewMinuteAndReschedules() {
        let clock = makeClock()
        clock.start()
        currentTime.date = Self.minuteStart.addingTimeInterval(-2 * 3600 + 7)
        clock.refresh()
        #expect(clock.currentMinute == Self.minuteStart.addingTimeInterval(-2 * 3600))
        #expect(scheduler.pendingDate == Self.minuteStart.addingTimeInterval(-2 * 3600 + 60))
        #expect(scheduler.hasPendingSchedule)
    }

    @Test func repeatedRefreshesWithinAMinuteKeepTheMinuteAndOneSchedule() {
        let clock = makeClock()
        clock.start()
        for offset in [20.0, 30, 45] {
            currentTime.date = Self.minuteStart.addingTimeInterval(offset)
            clock.refresh()
        }
        #expect(clock.currentMinute == Self.minuteStart)
        #expect(scheduler.hasPendingSchedule)
        #expect(Set(scheduler.scheduledDates) == [Self.minuteStart.addingTimeInterval(60)])
    }

    @Test func observersAreNotifiedOnlyWhenTheMinuteChanges() {
        let clock = makeClock()
        clock.start()
        let minuteChanges = ChangeCounter()
        withObservationTracking {
            _ = clock.currentMinute
        } onChange: {
            minuteChanges.increment()
        }
        currentTime.date = Self.minuteStart.addingTimeInterval(40)
        clock.refresh()
        #expect(minuteChanges.count == 0)

        currentTime.date = Self.minuteStart.addingTimeInterval(60)
        scheduler.fire()
        #expect(minuteChanges.count == 1)
    }

    @Test func stopCancelsThePendingTickAndRefreshDoesNotReArm() {
        let clock = makeClock()
        clock.start()
        clock.stop()
        #expect(!scheduler.hasPendingSchedule)
        currentTime.date = Self.minuteStart.addingTimeInterval(90)
        clock.refresh()
        #expect(clock.currentMinute == Self.minuteStart.addingTimeInterval(60))
        #expect(!scheduler.hasPendingSchedule)
    }
}

/// A mutable "now" shared between a test and the clock's time provider.
@MainActor
final class TimeBox {
    /// The time the clock reads.
    var date: Date

    /// Creates a box holding `date`.
    init(_ date: Date) {
        self.date = date
    }
}

/// Counts observation change callbacks, which may arrive from a nonisolated context.
final class ChangeCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    /// The number of recorded changes.
    var count: Int { lock.withLock { value } }

    /// Records one change.
    func increment() {
        lock.withLock { value += 1 }
    }
}
