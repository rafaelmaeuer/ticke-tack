import Foundation

/// Polls `condition` on the main actor until it holds or `timeout` elapses.
///
/// Observation-driven updates run in a later main-actor task, so tests await them with this helper instead of
/// asserting right after the change.
///
/// - Parameters:
///   - timeout: The longest time to wait.
///   - condition: The state the test expects to reach.
/// - Returns: Whether `condition` held before the timeout.
@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: @MainActor () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now.advanced(by: timeout)
    while !condition() {
        guard ContinuousClock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return true
}

/// Gives pending main-actor tasks time to run, for tests that check that something did not happen.
///
/// - Parameter duration: How long to let other tasks run.
@MainActor
func settle(for duration: Duration = .milliseconds(100)) async {
    try? await Task.sleep(for: duration)
}
