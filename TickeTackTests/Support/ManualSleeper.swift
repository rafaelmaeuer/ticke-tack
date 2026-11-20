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
