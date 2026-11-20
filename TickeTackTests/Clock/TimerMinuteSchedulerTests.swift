import Foundation
import Testing

@testable import TickeTack

/// Verifies the one-shot timer scheduler fires once and replaces a pending schedule (requirements 2.1, 2.8).
@MainActor @Suite struct TimerMinuteSchedulerTests {
    @Test func firesOnlyTheLatestScheduleOnce() async throws {
        let scheduler = TimerMinuteScheduler()
        var firedActions: [String] = []
        scheduler.schedule(at: Date().addingTimeInterval(0.05)) { firedActions.append("replaced") }
        scheduler.schedule(at: Date().addingTimeInterval(0.1)) { firedActions.append("latest") }

        let deadline = Date().addingTimeInterval(2)
        while firedActions.isEmpty, Date() < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(firedActions == ["latest"])
    }

    @Test func cancelPreventsThePendingAction() async throws {
        let scheduler = TimerMinuteScheduler()
        var hasFired = false
        scheduler.schedule(at: Date().addingTimeInterval(0.05)) { hasFired = true }
        scheduler.cancel()
        try await Task.sleep(for: .milliseconds(300))
        #expect(!hasFired)
    }
}
