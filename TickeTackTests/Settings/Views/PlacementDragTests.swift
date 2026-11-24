import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Drags the phrase marker with mouse events in a hosted window and checks that the drop moves the placement,
/// both in the bare preview and inside the design tab's form, whose rows compete for the drag (requirement 4.4).
@MainActor @Suite(.serialized, .enabled(if: !NSScreen.screens.isEmpty, "Needs a window server"))
struct PlacementDragTests {
    private let testDefaults: TestDefaults
    private let screen = ScreenDescriptor.fake(id: 1, name: "Main", isMain: true)

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.PlacementDrag")
    }

    @Test func aPlainDragGestureReceivesThePostedEvents() async throws {
        let box = DragBox()
        let size = PlacementPreview.Geometry(screen: screen).size
        let view = Color.gray
            .frame(width: size.width, height: size.height)
            .gesture(DragGesture(minimumDistance: 1).onEnded { box.translation = $0.translation })
        try await dragMarker(in: view, windowSize: size, by: 40)
        #expect(box.translation.width > 20)
    }

    @Test func draggingTheMarkerInThePreviewMovesThePlacement() async throws {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let view = PlacementPreview(settings: settings, screen: screen)
        try await dragMarker(in: view, windowSize: PlacementPreview.Geometry(screen: screen).size, by: 40)
        #expect(settings.textStyle.placement.x > 0.5)
        #expect(abs(settings.textStyle.placement.y - 0.5) < 0.01)
    }

    @Test func draggingTheMarkerInTheDesignTabMovesThePlacement() async throws {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let view = DesignSettingsView(settings: settings, screenProvider: FakeScreenProvider(screens: [screen]))
        try await dragMarker(in: view, windowSize: CGSize(width: 480, height: 520), by: 40)
        #expect(settings.textStyle.placement.x > 0.5)
        #expect(abs(settings.textStyle.placement.y - 0.5) < 0.01)
    }

    @Test func theMarkerTextHasNoTextInteractionViewThatWouldShowTheTextCursor() async throws {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let view = DesignSettingsView(settings: settings, screenProvider: FakeScreenProvider(screens: [screen]))
        let (window, _) = try await host(view, windowSize: CGSize(width: 480, height: 520))
        defer { window.close() }
        let hostingView = try #require(window.contentView)
        let previewFrame = try #require(
            windowFrame(ofViewSized: PlacementPreview.Geometry(screen: screen).size, in: hostingView)
        )

        let textViews = descendants(of: hostingView).filter { view in
            String(describing: type(of: view)).contains("TextInteraction")
                && previewFrame.contains(view.convert(view.bounds, to: nil))
        }
        #expect(textViews.isEmpty)
    }

    /// Hosts `view`, grabs the marker of a centered placement and drags it `distance` points to the right.
    private func dragMarker(in view: some View, windowSize: CGSize, by distance: CGFloat) async throws {
        let (window, start) = try await host(view, windowSize: windowSize)
        defer { window.close() }

        post(.leftMouseDown, at: start, in: window)
        for step in 1...8 {
            try await Task.sleep(for: .milliseconds(20))
            post(.leftMouseDragged, at: CGPoint(x: start.x + distance * CGFloat(step) / 8, y: start.y), in: window)
        }
        try await Task.sleep(for: .milliseconds(20))
        post(.leftMouseUp, at: CGPoint(x: start.x + distance, y: start.y), in: window)
        try await Task.sleep(for: .milliseconds(200))
    }

    /// Shows `view` in a key window and returns the window with the marker center of a centered placement.
    private func host(_ view: some View, windowSize: CGSize) async throws -> (NSWindow, CGPoint) {
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: 200, y: 200), size: windowSize),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let hostingView = NSHostingView(rootView: view)
        window.contentView = hostingView
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        hostingView.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(300))

        let geometry = PlacementPreview.Geometry(screen: screen)
        let previewFrame = try #require(windowFrame(ofViewSized: geometry.size, in: hostingView))
        // Window coordinates grow upwards; the preview's geometry grows downwards from its top edge.
        let start = CGPoint(
            x: previewFrame.minX + geometry.allowedArea.midX,
            y: previewFrame.maxY - geometry.allowedArea.midY
        )
        return (window, start)
    }

    /// The window frame of the first view in the hierarchy with `size`, within half a point.
    private func windowFrame(ofViewSized size: CGSize, in view: NSView) -> CGRect? {
        let frame = view.convert(view.bounds, to: nil)
        if abs(frame.width - size.width) < 0.5, abs(frame.height - size.height) < 0.5 {
            return frame
        }
        for subview in view.subviews {
            if let found = windowFrame(ofViewSized: size, in: subview) {
                return found
            }
        }
        return nil
    }

    private func descendants(of view: NSView) -> [NSView] {
        view.subviews + view.subviews.flatMap { descendants(of: $0) }
    }

    /// Posts a mouse event to the app's queue, so it takes the same path as a real click or drag.
    private func post(_ type: NSEvent.EventType, at point: CGPoint, in window: NSWindow) {
        guard
            let event = NSEvent.mouseEvent(
                with: type,
                location: point,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: 0,
                clickCount: 1,
                pressure: type == .leftMouseDown || type == .leftMouseDragged ? 1 : 0
            )
        else {
            return
        }
        NSApp.postEvent(event, atStart: false)
    }
}

/// Holds the translation a plain drag gesture reported on drop.
@MainActor
private final class DragBox {
    var translation = CGSize.zero
}
