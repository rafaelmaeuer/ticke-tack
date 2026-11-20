import Testing

@testable import TickeTack

/// A sleep the test ends explicitly, so debouncer tests do not depend on wall-clock timing.
@MainActor
final class ManualSleeper {
    private var waiters: [Int: CheckedContinuation<Void, any Error>] = [:]
    private var nextID = 0

    /// How many sleeps have started waiting in total.
    private(set) var startedCount = 0

    /// How many sleeps are still waiting.
    var waitingCount: Int { waiters.count }

    /// The `Debouncer.Sleep` closure backed by this sleeper.
    var sleep: Debouncer.Sleep {
        { [self] _ in try await self.wait() }
    }

    /// Ends every waiting sleep as if the delay had passed.
    func elapse() {
        let current = waiters
        waiters = [:]
        for continuation in current.values {
            continuation.resume()
        }
    }

    private func wait() async throws {
        let id = nextID
        nextID += 1
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else {
                    startedCount += 1
                    waiters[id] = continuation
                }
            }
        } onCancel: {
            Task { @MainActor in self.cancel(id) }
        }
    }

    private func cancel(_ id: Int) {
        waiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
    }
}

/// Polls `condition` on the main actor until it holds or `timeout` passes.
@MainActor
private func waitUntil(timeout: Duration = .seconds(5), _ condition: () -> Bool) async {
    let deadline = ContinuousClock.now.advanced(by: timeout)
    while !condition() && ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(5))
    }
}

/// Lets already enqueued main-actor work run.
@MainActor
private func settle() async {
    for _ in 0..<20 {
        await Task.yield()
    }
}

/// Verifies that bursts collapse into one action (requirement 3.6).
@MainActor
@Suite struct DebouncerTests {
    @Test func threeCallsWithinTheDelayRunTheActionOnce() async {
        let sleeper = ManualSleeper()
        let debouncer = Debouncer(delay: .milliseconds(500), sleep: sleeper.sleep)
        var runs = 0

        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.startedCount == 1 }
        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.startedCount == 2 && sleeper.waitingCount == 1 }
        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.startedCount == 3 && sleeper.waitingCount == 1 }
        #expect(runs == 0)

        sleeper.elapse()
        await waitUntil { runs == 1 }
        await settle()
        #expect(runs == 1)
    }

    @Test func aCallAfterTheDelayRunsTheActionAgain() async {
        let sleeper = ManualSleeper()
        let debouncer = Debouncer(delay: .milliseconds(500), sleep: sleeper.sleep)
        var runs = 0

        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.waitingCount == 1 }
        sleeper.elapse()
        await waitUntil { runs == 1 }

        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.waitingCount == 1 }
        #expect(runs == 1)
        sleeper.elapse()
        await waitUntil { runs == 2 }
        #expect(runs == 2)
    }

    @Test func cancelDropsThePendingAction() async {
        let sleeper = ManualSleeper()
        let debouncer = Debouncer(delay: .milliseconds(500), sleep: sleeper.sleep)
        var runs = 0

        debouncer.schedule { runs += 1 }
        await waitUntil { sleeper.waitingCount == 1 }
        debouncer.cancel()
        await waitUntil { sleeper.waitingCount == 0 }
        sleeper.elapse()
        await settle()
        #expect(runs == 0)
    }

    @Test func theDefaultSleepRunsTheActionOnceAfterTheRealDelay() async {
        let debouncer = Debouncer(delay: .milliseconds(50))
        var runs = 0

        debouncer.schedule { runs += 1 }
        debouncer.schedule { runs += 1 }
        debouncer.schedule { runs += 1 }
        #expect(runs == 0)
        await waitUntil { runs >= 1 }
        try? await Task.sleep(for: .milliseconds(200))
        #expect(runs == 1)
    }
}
