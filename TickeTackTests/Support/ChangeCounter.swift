import Foundation

/// Counts observation change callbacks or other events, which may arrive from a nonisolated context.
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
