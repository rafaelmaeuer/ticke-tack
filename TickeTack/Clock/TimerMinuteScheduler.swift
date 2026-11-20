import Foundation

/// A `MinuteScheduling` backed by a one-shot `Timer` on the main run loop (requirements 2.1, 2.8).
///
/// No repeating timer is used, so the app does no periodic work more often than once per minute. Scheduling again
/// invalidates the previous timer, so at most one timer exists.
@MainActor
final class TimerMinuteScheduler: MinuteScheduling {
    private let tolerance: TimeInterval
    private var timer: Timer?

    /// Creates a scheduler whose timers may fire up to `tolerance` seconds late, letting the system coalesce wake-ups.
    init(tolerance: TimeInterval = 0.1) {
        self.tolerance = tolerance
    }

    /// Schedules `action` once at `date` on the main run loop; replaces any pending timer.
    func schedule(at date: Date, _ action: @escaping @MainActor () -> Void) {
        cancel()
        let newTimer = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            // Timers added to `RunLoop.main` fire on the main thread, so main-actor isolation holds here.
            MainActor.assumeIsolated {
                self?.timer = nil
                action()
            }
        }
        newTimer.tolerance = tolerance
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    /// Invalidates the pending timer, if any.
    func cancel() {
        timer?.invalidate()
        timer = nil
    }
}
