import Foundation
import Observation

/// The single source of the current wall-clock minute (requirements 1.4, 2.1–2.6, 2.8).
///
/// Time comes from the injected `now` provider and ticks from the injected scheduler, so tests control both.
@MainActor @Observable
final class MinuteClock {
    /// The start of the minute containing the current time; changes only when the minute changes.
    private(set) var currentMinute: Date

    @ObservationIgnored private let now: @MainActor () -> Date
    @ObservationIgnored private let scheduler: any MinuteScheduling
    @ObservationIgnored private var isRunning = false

    /// Creates a clock that reads the time from `now` and schedules minute ticks on `scheduler`.
    init(now: @escaping @MainActor () -> Date, scheduler: any MinuteScheduling) {
        self.now = now
        self.scheduler = scheduler
        currentMinute = MinuteBoundary.startOfMinute(containing: now())
    }

    /// Recomputes `currentMinute` from `now()` and, while running, re-arms the scheduler for the next boundary.
    func refresh() {
        let date = now()
        let minute = MinuteBoundary.startOfMinute(containing: date)
        // Assigning only on change keeps observers quiet within one minute (requirement 2.2).
        if minute != currentMinute {
            currentMinute = minute
        }
        guard isRunning else { return }
        scheduler.schedule(at: MinuteBoundary.nextBoundary(after: date)) { [weak self] in
            self?.refresh()
        }
    }

    /// Refreshes the current minute and begins ticking on every minute boundary.
    func start() {
        isRunning = true
        refresh()
    }

    /// Stops ticking by cancelling the pending schedule.
    func stop() {
        isRunning = false
        scheduler.cancel()
    }
}
