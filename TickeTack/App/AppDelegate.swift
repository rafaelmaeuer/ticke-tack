import AppKit

/// Owns the app's lifetime: builds the production coordinator, starts it at launch and stops it at termination
/// (requirements 1.8, 6.4, 6.6, 8.5).
///
/// Inside a unit-test host the production coordinator is never built, so the tests neither read the real defaults
/// and login item status nor start a timer or open overlay windows; hosted tests build their own coordinators.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The running app's delegate. `NSApp.delegate` is SwiftUI's adaptor object, so hosted tests reach the
    /// instance through this reference.
    static weak var shared: AppDelegate?

    /// The production coordinator, or `nil` inside a unit-test host. Held strongly because the coordinator's own
    /// callbacks capture it weakly.
    private(set) var coordinator: AppCoordinator?

    /// Shows the settings window when the running app is opened again; tests replace it with a recorder.
    var showSettings: @MainActor () -> Void = {}

    /// Creates the delegate and, unless the process is a unit-test host, the production coordinator.
    override init() {
        super.init()
        showSettings = { [weak self] in self?.coordinator?.showSettings() }
        Self.shared = self
        if !Self.isRunningAsTestHost() {
            coordinator = AppCoordinator.production()
        }
    }

    /// Reports whether the process runs as a unit-test host, which `xcodebuild test` marks with the
    /// `XCTestConfigurationFilePath` environment variable.
    static func isRunningAsTestHost(environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
        environment["XCTestConfigurationFilePath"] != nil
    }

    /// Starts the clock and shows the overlays (requirement 1.8).
    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator?.start()
    }

    /// Shows the settings when the user opens the running app again, for example from the Finder or Spotlight, so
    /// they stay reachable while the menu bar item is hidden (requirement 6.9).
    ///
    /// Returns `false` because the app has no window AppKit should restore. The first launch does not call this,
    /// so the app starts in the background.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    /// Removes the overlays and stops the clock before the process ends (requirement 6.4).
    func applicationWillTerminate(_ notification: Notification) {
        coordinator?.stop()
    }
}
