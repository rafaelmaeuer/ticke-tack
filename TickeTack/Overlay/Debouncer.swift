/// Collapses a burst of calls into one action that runs after the calls settle (requirement 3.6).
@MainActor
final class Debouncer {
    /// Suspends for a duration; throws when the waiting task is cancelled.
    typealias Sleep = @Sendable (Duration) async throws -> Void

    private let delay: Duration
    private let sleep: Sleep
    private var pending: Task<Void, Never>?

    /// Creates a debouncer that waits `delay` (production: 0.5 s) using `sleep`, which tests may replace.
    init(delay: Duration, sleep: @escaping Sleep = { try await Task.sleep(for: $0) }) {
        self.delay = delay
        self.sleep = sleep
    }

    /// Cancels any pending action and runs `action` once `delay` has passed without another call.
    func schedule(_ action: @escaping @MainActor () -> Void) {
        pending?.cancel()
        let sleep = sleep
        let delay = delay
        pending = Task { [weak self] in
            do {
                try await sleep(delay)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            self?.pending = nil
            action()
        }
    }

    /// Drops the pending action, if any, without running it.
    func cancel() {
        pending?.cancel()
        pending = nil
    }
}
