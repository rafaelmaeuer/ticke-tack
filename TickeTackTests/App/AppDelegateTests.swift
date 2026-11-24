import AppKit
import Testing

@testable import TickeTack

/// Verifies that opening the running app again shows the settings and stops AppKit's default re-open handling
/// (requirement 6.9).
///
/// The tests use the test host's delegate, which has no coordinator, and restore its show action afterwards.
@MainActor @Suite(.serialized) struct AppDelegateTests {
    @Test func reopeningCallsTheShowSettingsActionAndReturnsFalse() throws {
        let delegate = try #require(AppDelegate.shared)
        let original = delegate.showSettings
        defer { delegate.showSettings = original }
        var shows = 0
        delegate.showSettings = { shows += 1 }

        let handled = delegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: false)

        #expect(shows == 1)
        #expect(!handled)
    }

    @Test func reopeningShowsTheSettingsEvenWithVisibleWindows() throws {
        let delegate = try #require(AppDelegate.shared)
        let original = delegate.showSettings
        defer { delegate.showSettings = original }
        var shows = 0
        delegate.showSettings = { shows += 1 }

        let handled = delegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: true)

        #expect(shows == 1)
        #expect(!handled)
    }

    @Test func theApplicationsDelegateForwardsReopenToTheAppDelegate() throws {
        let delegate = try #require(AppDelegate.shared)
        let original = delegate.showSettings
        defer { delegate.showSettings = original }
        var shows = 0
        delegate.showSettings = { shows += 1 }
        let applicationDelegate = try #require(NSApp.delegate)

        _ = applicationDelegate.applicationShouldHandleReopen?(NSApp, hasVisibleWindows: false)

        #expect(shows == 1)
    }
}
