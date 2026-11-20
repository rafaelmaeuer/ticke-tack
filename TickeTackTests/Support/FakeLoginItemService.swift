import Foundation

@testable import TickeTack

/// A `LoginItemService` test double with a scripted status and scripted errors; it never touches the real
/// login items.
@MainActor
final class FakeLoginItemService: LoginItemService {
    /// The status the next read returns; change it to simulate an edit in System Settings.
    var currentStatus: LoginItemStatus

    /// The status a successful `register()` switches to.
    var statusAfterRegister: LoginItemStatus = .enabled

    /// The error `register()` and `unregister()` throw, or `nil` to succeed.
    var errorToThrow: (any Error)?

    /// How often `status` was read.
    private(set) var statusReadCount = 0

    /// How often `register()` was called.
    private(set) var registerCallCount = 0

    /// How often `unregister()` was called.
    private(set) var unregisterCallCount = 0

    /// How often `openSystemSettings()` was called.
    private(set) var openSystemSettingsCallCount = 0

    /// Creates a fake reporting `status`; a new install is `.notRegistered`.
    init(status: LoginItemStatus = .notRegistered) {
        currentStatus = status
    }

    /// Returns the scripted status and counts the read.
    var status: LoginItemStatus {
        statusReadCount += 1
        return currentStatus
    }

    /// Counts the call, then throws the scripted error or switches to `statusAfterRegister`.
    func register() throws {
        registerCallCount += 1
        if let errorToThrow {
            throw errorToThrow
        }
        currentStatus = statusAfterRegister
    }

    /// Counts the call, then throws the scripted error or switches to `.notRegistered`.
    func unregister() throws {
        unregisterCallCount += 1
        if let errorToThrow {
            throw errorToThrow
        }
        currentStatus = .notRegistered
    }

    /// Counts the call.
    func openSystemSettings() {
        openSystemSettingsCallCount += 1
    }
}

/// An error with a fixed description for login item failure tests.
struct FakeLoginItemError: LocalizedError {
    /// The text returned as `localizedDescription`.
    var errorDescription: String? { "Vorgang nicht erlaubt." }
}
