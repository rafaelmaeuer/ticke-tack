import Foundation

@testable import TickeTack

/// A `MinuteScheduling` test double that records scheduled dates and fires the pending action on demand.
@MainActor
final class FakeMinuteScheduler: MinuteScheduling {
    /// Every date passed to `schedule(at:_:)`, in call order.
    private(set) var scheduledDates: [Date] = []
    /// The number of `cancel()` calls.
    private(set) var cancelCount = 0
    private var pendingAction: (@MainActor () -> Void)?
    /// The date of the pending schedule, or `nil` when nothing is pending.
    private(set) var pendingDate: Date?

    /// Whether a schedule is pending; the fake holds at most one, like the real scheduler.
    var hasPendingSchedule: Bool { pendingAction != nil }

    /// Records `date` and replaces any pending action.
    func schedule(at date: Date, _ action: @escaping @MainActor () -> Void) {
        scheduledDates.append(date)
        pendingDate = date
        pendingAction = action
    }

    /// Drops the pending action.
    func cancel() {
        cancelCount += 1
        pendingDate = nil
        pendingAction = nil
    }

    /// Runs the pending action once, as the real scheduler would at the scheduled date.
    func fire() {
        let action = pendingAction
        pendingDate = nil
        pendingAction = nil
        action?()
    }
}
