import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the desktop-level, click-through overlay window and the phrase layout inside it
/// (requirements 1.2, 1.3, 1.5–1.7, 1.9, 4.5–4.7, 4.11).
///
/// Every test closes each window it creates before returning and checks that no overlay window stays visible.
@MainActor @Suite(.serialized, .enabled(if: !NSScreen.screens.isEmpty, "Needs a connected display"))
struct OverlayWindowTests {
    /// A 640 × 480 screen with a 24 pt menu bar and a 70 pt bottom Dock.
    private static let sampleScreen = ScreenDescriptor(
        displayID: 9_001,
        name: "Sample",
        frame: CGRect(x: 0, y: 0, width: 640, height: 480),
        visibleFrame: CGRect(x: 0, y: 70, width: 640, height: 386),
        isMain: false
    )

    private let testDefaults: TestDefaults
    private let scheduler = FakeMinuteScheduler()

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.OverlayWindow")
    }

    private func makeModels() -> (settings: SettingsStore, phrase: PhraseProvider) {
        let settings = SettingsStore(defaults: testDefaults.defaults)
        let minute = Date(timeIntervalSince1970: 1_795_696_440)
        let clock = MinuteClock(now: { minute }, scheduler: scheduler)
        clock.start()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        let phrase = PhraseProvider(clock: clock, settings: settings, calendar: { calendar })
        return (settings, phrase)
    }

    private func mainScreen() throws -> ScreenDescriptor {
        try #require(SystemScreenProvider().screens().first { $0.isMain } ?? SystemScreenProvider().screens().first)
    }

    private func close(_ window: OverlayWindow) {
        window.close()
        #expect(!window.isVisible)
        // Only this test's window is checked: other suites may hold overlay windows open in parallel.
        #expect(!NSApp.windows.contains { $0 === window && $0.isVisible })
    }

    // MARK: Window configuration

    @Test func aCreatedWindowSitsOneLevelAboveTheDesktopAndPassesClicksThrough() throws {
        let screen = try mainScreen()
        let window = OverlayWindow(screen: screen, content: Color.clear)
        defer { close(window) }

        #expect(window.level.rawValue == Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        #expect(window.level == OverlayWindow.desktopLevel)
        #expect(window.collectionBehavior.contains(.canJoinAllSpaces))
        #expect(window.collectionBehavior.contains(.stationary))
        #expect(window.collectionBehavior.contains(.ignoresCycle))
        #expect(window.ignoresMouseEvents)
    }

    @Test func aCreatedWindowIsTransparentQuietAndHiddenFromWindowLists() throws {
        let screen = try mainScreen()
        let window = OverlayWindow(screen: screen, content: Color.clear)
        defer { close(window) }

        #expect(window.styleMask == .borderless)
        #expect(!window.isOpaque)
        #expect(window.backgroundColor == .clear)
        #expect(!window.hasShadow)
        #expect(!window.isReleasedWhenClosed)
        #expect(window.animationBehavior == .none)
        #expect(window.isExcludedFromWindowsMenu)
        #expect(!window.canBecomeKey)
        #expect(!window.canBecomeMain)
    }

    @Test func aCreatedWindowCoversTheScreenFrameAndItsHostingViewDoesNotSizeIt() throws {
        let screen = try mainScreen()
        let window = OverlayWindow(screen: screen, content: Color.clear)
        defer { close(window) }

        #expect(window.frame == screen.frame)
        let hostingView = try #require(window.contentView as? NSHostingView<AnyView>)
        #expect(hostingView.sizingOptions.isEmpty)
    }

    @Test func updatingMovesTheWindowToTheNewScreenFrame() throws {
        let window = OverlayWindow(screen: try mainScreen(), content: Color.clear)
        defer { close(window) }

        window.update(screen: Self.sampleScreen, content: Color.clear)
        #expect(window.frame == Self.sampleScreen.frame)
    }

    @Test func aClosedWindowIsReleasedOnceTheOwnerDropsIt() async {
        weak var releasedWindow: OverlayWindow?
        autoreleasepool {
            let window = OverlayWindow(screen: Self.sampleScreen, content: Color.clear)
            releasedWindow = window
            close(window)
        }
        #expect(await waitUntil { releasedWindow == nil })
    }

    // MARK: Phrase layout

    /// Hosts the phrase view for the sample screen in a window and returns the text frame it reports.
    private func layOutPhrase(
        fontSize: Double,
        placement: TextPlacement
    ) async throws -> (frame: CGRect, layout: OverlayLayout, phrase: String) {
        let models = makeModels()
        models.settings.textStyle.fontSize = fontSize
        models.settings.textStyle.placement = placement
        let layout = OverlayLayout(screen: Self.sampleScreen)
        let frameBox = FrameBox()
        let view = PhraseOverlayView(
            phrase: models.phrase,
            settings: models.settings,
            layout: layout,
            fontResolver: FontResolver(),
            onTextFrameChange: { frameBox.frame = $0 }
        )
        let window = OverlayWindow(screen: Self.sampleScreen, content: view)
        defer { close(window) }

        window.contentView?.layoutSubtreeIfNeeded()
        #expect(await waitUntil { frameBox.frame != nil })
        return (try #require(frameBox.frame), layout, models.phrase.phrase)
    }

    @Test(arguments: [
        TextPlacement(x: 0, y: 0), .center, TextPlacement(x: 1, y: 1), TextPlacement(x: 1, y: 0.5),
    ])
    func thePhraseStaysInsideTheInsetsAndWrapsAtTheMaximumTextWidth(placement: TextPlacement) async throws {
        let fontSize = 120.0
        let (textFrame, layout, phrase) = try await layOutPhrase(fontSize: fontSize, placement: placement)
        let size = Self.sampleScreen.frame.size

        #expect(!phrase.isEmpty)
        #expect(textFrame.width > 0)
        #expect(textFrame.width <= layout.maxTextWidth)
        // The phrase at 120 pt is wider than the 544 pt maximum, so it must wrap onto further lines.
        #expect(textFrame.height > 1.5 * fontSize)
        #expect(textFrame.minX >= layout.insets.leading)
        #expect(textFrame.minY >= layout.insets.top)
        #expect(textFrame.maxX <= size.width - layout.insets.trailing)
        #expect(textFrame.maxY <= size.height - layout.insets.bottom)
    }

    @Test(arguments: [
        TextPlacement(x: 0, y: 0), .center, TextPlacement(x: 1, y: 1), TextPlacement(x: 1, y: 0.5),
        TextPlacement(x: 0.25, y: 0.75),
    ])
    func aShortPhraseSitsAtItsPlacementInsideTheInsets(placement: TextPlacement) async throws {
        let (textFrame, layout, _) = try await layOutPhrase(fontSize: 12, placement: placement)
        let size = Self.sampleScreen.frame.size
        let area = CGRect(
            x: layout.insets.leading,
            y: layout.insets.top,
            width: size.width - layout.insets.leading - layout.insets.trailing,
            height: size.height - layout.insets.top - layout.insets.bottom
        )
        let expected = PlacementLayout.origin(for: textFrame.size, in: area, placement: placement)

        // At 12 pt the phrase fits on one line, so it is narrower than the area and its place shows the placement.
        #expect(textFrame.width < area.width)
        #expect(abs(textFrame.minX - expected.x) < 1)
        #expect(abs(textFrame.minY - expected.y) < 1)
        #expect(area.insetBy(dx: -0.5, dy: -0.5).contains(textFrame))
    }
}

/// Holds the latest text frame reported by the phrase view.
@MainActor
private final class FrameBox {
    var frame: CGRect?
}
