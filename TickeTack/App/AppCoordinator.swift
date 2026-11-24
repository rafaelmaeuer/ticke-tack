import AppKit
import Observation
import os

/// The composition root: builds the models, adapters and the overlay controller and wires them together
/// (requirements 1.1, 1.4, 2.3–2.7, 3.8, 8.5).
///
/// Every dependency is injected through the designated initializer so tests can build a coordinator from isolated
/// defaults, fakes and private notification centers. ``production()`` is the only place that touches system
/// singletons.
@MainActor
final class AppCoordinator {
    /// The persisted user settings, loaded from the injected defaults (requirement 8.5).
    let settings: SettingsStore
    /// The source of the current wall-clock minute.
    let clock: MinuteClock
    /// The phrase of the current minute, shared by every overlay window.
    let phrase: PhraseProvider
    /// The launch-at-login state for the settings window.
    let loginItem: LoginItemModel
    /// The owner of the overlay windows.
    let overlay: OverlayController
    /// The source of the connected displays, shared with the settings window.
    let screens: any ScreenProviding
    /// The settings window; it opens only when ``showSettings()`` is called.
    let settingsWindow: SettingsWindowController

    private let fontResolver: FontResolver
    private var monitor: SystemTimeEventMonitor?
    private var isRunning = false
    /// Incremented on every start, so an observation armed during an earlier run ends instead of re-arming.
    private var runGeneration = 0
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "TickeTack", category: "AppCoordinator")

    /// Creates a stopped coordinator from its dependencies.
    ///
    /// - Parameters:
    ///   - defaults: The defaults the settings are read from and written to.
    ///   - scheduler: Schedules the minute ticks.
    ///   - now: Supplies the current time.
    ///   - calendar: Supplies the calendar for each phrase computation.
    ///   - screens: The source of the connected displays.
    ///   - loginService: The launch-at-login service.
    ///   - notificationCenter: Center for clock, time zone, day, locale and screen-parameter notifications.
    ///   - workspaceCenter: Center for wake notifications.
    ///   - debounceDelay: How long screen changes must settle before the overlays are rebuilt.
    init(
        defaults: UserDefaults,
        scheduler: any MinuteScheduling,
        now: @escaping @MainActor () -> Date,
        calendar: @escaping @MainActor () -> Calendar,
        screens: any ScreenProviding,
        loginService: any LoginItemService,
        notificationCenter: NotificationCenter,
        workspaceCenter: NotificationCenter,
        debounceDelay: Duration
    ) {
        let settings = SettingsStore(defaults: defaults)
        let clock = MinuteClock(now: now, scheduler: scheduler)
        let phrase = PhraseProvider(clock: clock, settings: settings, calendar: calendar)
        let fontResolver = FontResolver()
        self.settings = settings
        self.clock = clock
        self.phrase = phrase
        self.screens = screens
        self.fontResolver = fontResolver
        let loginItem = LoginItemModel(service: loginService)
        self.loginItem = loginItem
        settingsWindow = SettingsWindowController(
            settings: settings,
            loginItem: loginItem,
            screenProvider: screens,
            fontResolver: fontResolver
        )
        overlay = OverlayController(
            screens: screens,
            settings: settings,
            phrase: phrase,
            fontResolver: fontResolver,
            debouncer: Debouncer(delay: debounceDelay),
            center: notificationCenter
        )
        monitor = SystemTimeEventMonitor(center: notificationCenter, workspaceCenter: workspaceCenter) {
            [weak self] event in
            self?.handle(event)
        }
    }

    /// Builds the coordinator for the running app from the system's defaults, timer, screens, login items and
    /// notification centers.
    static func production() -> AppCoordinator {
        AppCoordinator(
            defaults: .standard,
            scheduler: TimerMinuteScheduler(),
            now: { Date() },
            calendar: { .autoupdatingCurrent },
            screens: SystemScreenProvider(),
            loginService: SystemLoginItemService(),
            notificationCenter: .default,
            workspaceCenter: NSWorkspace.shared.notificationCenter,
            debounceDelay: .milliseconds(500)
        )
    }

    /// Starts the clock, the system event monitor and the overlays, and follows the monitor selection; repeated
    /// calls do nothing.
    func start() {
        guard !isRunning else { return }
        isRunning = true
        runGeneration += 1
        clock.start()
        monitor?.start()
        overlay.start()
        observeMonitorSelection(generation: runGeneration)
    }

    /// Stops the event monitor and the clock and removes every overlay window (requirement 6.4).
    func stop() {
        guard isRunning else { return }
        isRunning = false
        monitor?.stop()
        overlay.tearDown()
        clock.stop()
    }

    /// Shows the settings window in front of other windows (requirements 6.3, 6.9).
    func showSettings() {
        settingsWindow.show()
    }

    /// Re-reads the minute and recomputes the phrase after a system time event (requirements 2.3–2.6).
    private func handle(_ event: SystemTimeEventMonitor.Event) {
        logger.debug("System time event: \(String(describing: event), privacy: .public)")
        switch event {
        case .timeZoneChanged:
            // The cached system time zone must be dropped before anything reads the calendar again.
            NSTimeZone.resetSystemTimeZone()
            clock.refresh()
        case .didWake, .screensDidWake, .clockChanged, .dayChanged:
            clock.refresh()
        case .localeChanged:
            break
        }
        // A changed minute already recomputes through observation; this covers time zone, locale and day changes
        // that keep the minute.
        phrase.recompute()
    }

    /// Reconciles the overlays whenever the monitor selection changes (requirement 3.8).
    ///
    /// Observation reports a change before the new value is stored, so the reconcile runs in a later main-actor
    /// task that reads the new value.
    private func observeMonitorSelection(generation: Int) {
        withObservationTracking {
            _ = settings.monitorSelection
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.isRunning, self.runGeneration == generation else { return }
                self.overlay.reconcile()
                self.observeMonitorSelection(generation: generation)
            }
        }
    }
}
