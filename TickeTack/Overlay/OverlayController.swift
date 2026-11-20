import AppKit

/// Keeps exactly one overlay window on every screen that should show the phrase (requirements 1.1, 3.2–3.6, 6.4).
///
/// Windows are keyed by display ID. Each reconcile reads the connected screens, picks the targets for the stored
/// monitor selection and creates, moves or removes windows so they match. Screen-parameter changes are debounced, so
/// a burst of display changes leads to a single reconcile once the changes settle.
@MainActor
final class OverlayController {
    private let screens: any ScreenProviding
    private let settings: SettingsStore
    private let phrase: PhraseProvider
    private let fontResolver: FontResolver
    private let debouncer: Debouncer
    private let center: NotificationCenter
    private var screenObserver: (any NSObjectProtocol)?

    /// The visible overlay windows by display ID, for tests and diagnostics.
    private(set) var windows: [CGDirectDisplayID: OverlayWindow] = [:]

    /// The displays that currently show an overlay window.
    var displayIDs: Set<CGDirectDisplayID> { Set(windows.keys) }

    /// Creates a stopped controller without windows.
    ///
    /// - Parameters:
    ///   - screens: The source of the connected displays.
    ///   - settings: The source of the monitor selection and the text style.
    ///   - phrase: The phrase shown in every window.
    ///   - fontResolver: Resolves the stored font family for the phrase view.
    ///   - debouncer: Collapses screen-change bursts; production uses a 0.5 s delay.
    ///   - center: Center that posts `NSApplication.didChangeScreenParametersNotification`.
    init(
        screens: any ScreenProviding,
        settings: SettingsStore,
        phrase: PhraseProvider,
        fontResolver: FontResolver,
        debouncer: Debouncer,
        center: NotificationCenter = .default
    ) {
        self.screens = screens
        self.settings = settings
        self.phrase = phrase
        self.fontResolver = fontResolver
        self.debouncer = debouncer
        self.center = center
    }

    /// Shows the overlays for the current screens and starts observing screen changes; repeated calls only reconcile.
    func start() {
        if screenObserver == nil {
            screenObserver = center.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                // Observers registered with the main queue run on the main thread, so main-actor isolation holds here.
                MainActor.assumeIsolated {
                    self?.scheduleReconcile()
                }
            }
        }
        reconcile()
    }

    /// Brings the windows in line with the connected screens and the monitor selection.
    ///
    /// New target screens get a window that is shown at once, kept screens get their window moved to the current
    /// geometry, and windows of screens that are no longer targeted are ordered out and closed.
    func reconcile() {
        let targets = ScreenSelection.targets(for: settings.monitorSelection, in: screens.screens())
        let plan = OverlayPlan.make(existing: displayIDs, targets: targets)
        for displayID in plan.remove {
            if let window = windows.removeValue(forKey: displayID) {
                close(window)
            }
        }
        for screen in plan.update {
            windows[screen.displayID]?.update(screen: screen, content: makeView(for: screen))
        }
        for screen in plan.create {
            let window = OverlayWindow(screen: screen, content: makeView(for: screen))
            window.orderFrontRegardless()
            windows[screen.displayID] = window
        }
    }

    /// Reconciles once the screen changes have settled for the debouncer's delay (requirement 3.6).
    func scheduleReconcile() {
        debouncer.schedule { [weak self] in
            self?.reconcile()
        }
    }

    /// Stops observing screen changes, drops a pending reconcile and closes every window (requirement 6.4).
    func tearDown() {
        if let screenObserver {
            center.removeObserver(screenObserver)
            self.screenObserver = nil
        }
        debouncer.cancel()
        for window in windows.values {
            close(window)
        }
        windows.removeAll()
    }

    private func makeView(for screen: ScreenDescriptor) -> PhraseOverlayView {
        PhraseOverlayView(
            phrase: phrase,
            settings: settings,
            layout: OverlayLayout(screen: screen),
            fontResolver: fontResolver
        )
    }

    private func close(_ window: OverlayWindow) {
        window.orderOut(nil)
        window.close()
    }
}
