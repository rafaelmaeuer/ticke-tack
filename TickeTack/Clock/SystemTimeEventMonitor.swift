import AppKit
import Foundation

/// Translates system time events into calls of a single main-actor handler (requirements 2.3, 2.4, 2.5, 2.6).
///
/// Wake events are observed on the workspace notification center; clock, time zone, day and locale changes on the
/// regular notification center. Both centers are injected so tests can post on private instances.
@MainActor
final class SystemTimeEventMonitor {
    /// A system event after which the current minute must be re-read.
    enum Event: Sendable, Equatable {
        /// The Mac woke from sleep.
        case didWake
        /// The displays woke from sleep.
        case screensDidWake
        /// The system clock was set.
        case clockChanged
        /// The system time zone changed.
        case timeZoneChanged
        /// The calendar day changed.
        case dayChanged
        /// The current locale changed.
        case localeChanged
    }

    private let center: NotificationCenter
    private let workspaceCenter: NotificationCenter
    private let handler: @MainActor (Event) -> Void
    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []

    /// Creates a stopped monitor.
    ///
    /// - Parameters:
    ///   - center: Center for clock, time zone, day and locale notifications.
    ///   - workspaceCenter: Center for wake notifications; `NSWorkspace.shared.notificationCenter` in production.
    ///   - handler: Called on the main actor with each observed event.
    init(
        center: NotificationCenter = .default,
        workspaceCenter: NotificationCenter,
        handler: @escaping @MainActor (Event) -> Void
    ) {
        self.center = center
        self.workspaceCenter = workspaceCenter
        self.handler = handler
    }

    /// Starts observing all six notifications; does nothing when already started.
    func start() {
        guard observers.isEmpty else { return }
        observe(NSWorkspace.didWakeNotification, on: workspaceCenter, as: .didWake)
        observe(NSWorkspace.screensDidWakeNotification, on: workspaceCenter, as: .screensDidWake)
        observe(.NSSystemClockDidChange, on: center, as: .clockChanged)
        observe(.NSSystemTimeZoneDidChange, on: center, as: .timeZoneChanged)
        observe(.NSCalendarDayChanged, on: center, as: .dayChanged)
        observe(NSLocale.currentLocaleDidChangeNotification, on: center, as: .localeChanged)
    }

    /// Removes all observers; no handler calls follow.
    func stop() {
        for observer in observers {
            observer.center.removeObserver(observer.token)
        }
        observers.removeAll()
    }

    private func observe(_ name: Notification.Name, on notificationCenter: NotificationCenter, as event: Event) {
        let handler = handler
        let token = notificationCenter.addObserver(forName: name, object: nil, queue: .main) { _ in
            // Observers registered with the main queue run on the main thread, so main-actor isolation holds here.
            MainActor.assumeIsolated {
                handler(event)
            }
        }
        observers.append((center: notificationCenter, token: token))
    }
}
