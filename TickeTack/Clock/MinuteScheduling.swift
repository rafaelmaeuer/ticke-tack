import Foundation

/// Runs an action once at a given date; at most one schedule is pending at any time (requirements 2.1, 2.8).
@MainActor
protocol MinuteScheduling: AnyObject {
    /// Schedules `action` once at `date`; replaces any pending schedule.
    func schedule(at date: Date, _ action: @escaping @MainActor () -> Void)

    /// Cancels the pending schedule, if any.
    func cancel()
}
