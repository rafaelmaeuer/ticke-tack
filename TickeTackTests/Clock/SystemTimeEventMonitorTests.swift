import AppKit
import Foundation
import Testing

@testable import TickeTack

/// Verifies system time notifications are translated into monitor events (requirements 2.3, 2.4, 2.5, 2.6).
@MainActor @Suite struct SystemTimeEventMonitorTests {
    private let center = NotificationCenter()
    private let workspaceCenter = NotificationCenter()

    @Test(
        arguments: [
            (NSWorkspace.didWakeNotification, true, SystemTimeEventMonitor.Event.didWake),
            (NSWorkspace.screensDidWakeNotification, true, .screensDidWake),
            (Notification.Name.NSSystemClockDidChange, false, .clockChanged),
            (Notification.Name.NSSystemTimeZoneDidChange, false, .timeZoneChanged),
            (Notification.Name.NSCalendarDayChanged, false, .dayChanged),
            (NSLocale.currentLocaleDidChangeNotification, false, .localeChanged),
        ]
    )
    func postingNotificationCallsHandlerWithMatchingEvent(
        name: Notification.Name,
        isWorkspaceEvent: Bool,
        expectedEvent: SystemTimeEventMonitor.Event
    ) async throws {
        let recorder = EventRecorder()
        let monitor = SystemTimeEventMonitor(center: center, workspaceCenter: workspaceCenter) { event in
            recorder.events.append(event)
        }
        monitor.start()
        defer { monitor.stop() }

        let postingCenter = isWorkspaceEvent ? workspaceCenter : center
        postingCenter.post(name: name, object: nil)
        try await recorder.waitForEvents(count: 1)

        #expect(recorder.events == [expectedEvent])
    }

    @Test func eventsArePostedOnlyOnTheirOwnCenter() async throws {
        let recorder = EventRecorder()
        let monitor = SystemTimeEventMonitor(center: center, workspaceCenter: workspaceCenter) { event in
            recorder.events.append(event)
        }
        monitor.start()
        defer { monitor.stop() }

        center.post(name: NSWorkspace.didWakeNotification, object: nil)
        workspaceCenter.post(name: .NSSystemClockDidChange, object: nil)
        workspaceCenter.post(name: .NSCalendarDayChanged, object: nil)
        try await recorder.settle()

        #expect(recorder.events.isEmpty)
    }

    @Test func stoppingRemovesAllObservers() async throws {
        let recorder = EventRecorder()
        let monitor = SystemTimeEventMonitor(center: center, workspaceCenter: workspaceCenter) { event in
            recorder.events.append(event)
        }
        monitor.start()
        center.post(name: .NSSystemClockDidChange, object: nil)
        try await recorder.waitForEvents(count: 1)

        monitor.stop()
        workspaceCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
        workspaceCenter.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
        center.post(name: .NSSystemClockDidChange, object: nil)
        center.post(name: .NSSystemTimeZoneDidChange, object: nil)
        center.post(name: .NSCalendarDayChanged, object: nil)
        center.post(name: NSLocale.currentLocaleDidChangeNotification, object: nil)
        try await recorder.settle()

        #expect(recorder.events == [.clockChanged])
    }

    @Test func startingTwiceDeliversEachEventOnce() async throws {
        let recorder = EventRecorder()
        let monitor = SystemTimeEventMonitor(center: center, workspaceCenter: workspaceCenter) { event in
            recorder.events.append(event)
        }
        monitor.start()
        monitor.start()
        defer { monitor.stop() }

        center.post(name: .NSCalendarDayChanged, object: nil)
        try await recorder.waitForEvents(count: 1)
        try await recorder.settle()

        #expect(recorder.events == [.dayChanged])
    }
}

/// Collects delivered events and lets tests await asynchronous main-queue delivery.
@MainActor
private final class EventRecorder {
    var events: [SystemTimeEventMonitor.Event] = []

    func waitForEvents(count: Int) async throws {
        let deadline = Date().addingTimeInterval(2)
        while events.count < count, Date() < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Gives any queued main-queue deliveries time to run before asserting their absence.
    func settle() async throws {
        try await Task.sleep(for: .milliseconds(100))
    }
}
