import Testing

@testable import TickeTack

/// Verifies that the unit-test host never builds the production coordinator, so hosted tests neither read the real
/// defaults and login item status nor start a timer or open overlay windows (requirements 6.1, 8.5).
///
/// It does not count windows globally, because other suites create and close their own windows.
@MainActor struct TestHostTests {
    @Test func theAppDelegateIsReachableInsideTheTestHost() {
        #expect(AppDelegate.shared != nil)
    }

    @Test func theTestHostIsDetected() {
        #expect(AppDelegate.isRunningAsTestHost())
    }

    @Test func noProductionCoordinatorExistsInsideTheTestHost() throws {
        let delegate = try #require(AppDelegate.shared)

        #expect(delegate.coordinator == nil)
    }
}
