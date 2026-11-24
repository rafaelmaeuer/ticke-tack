import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the placement preview: the display it shows, its hosted layout and that drop and arrow keys write the
/// placement to the settings store (requirements 4.4, 4.10, 4.12, 8.7).
@MainActor @Suite(.serialized) struct PlacementPreviewTests {
    private let testDefaults: TestDefaults
    private var defaults: UserDefaults { testDefaults.defaults }

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.PlacementPreview")
    }

    private func makeStore() -> SettingsStore {
        SettingsStore(defaults: defaults)
    }

    private let main = ScreenDescriptor.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)
    private let external = ScreenDescriptor.fake(id: 2, name: "Studio Display")

    // MARK: Preview display

    @Test func allDisplaysPreviewTheFirstDisplay() {
        let screen = PlacementPreview.previewScreen(selection: .allDisplays, screens: [external, main])
        #expect(screen == external)
    }

    @Test func aPresentSingleDisplayIsPreviewed() {
        let selection = MonitorSelection.display(id: 2, name: "Studio Display")
        #expect(PlacementPreview.previewScreen(selection: selection, screens: [main, external]) == external)
    }

    @Test func anAbsentSingleDisplayFallsBackToTheMainDisplay() {
        let selection = MonitorSelection.display(id: 9, name: "Weg")
        #expect(PlacementPreview.previewScreen(selection: selection, screens: [external, main]) == main)
    }

    @Test func noDisplaysYieldNoPreviewDisplay() {
        #expect(PlacementPreview.previewScreen(selection: .allDisplays, screens: []) == nil)
    }

    // MARK: Geometry

    @Test func theGeometryKeepsTheDisplayAspectRatioAndScalesTheAllowedArea() {
        let geometry = PlacementPreview.Geometry(screen: main)
        let layout = OverlayLayout(screen: main)
        let scale = PlacementPreview.previewWidth / main.frame.width

        #expect(geometry.scale == scale)
        #expect(geometry.size.width == PlacementPreview.previewWidth)
        #expect(abs(geometry.size.height - main.frame.height * scale) < 0.001)
        #expect(abs(geometry.allowedArea.minX - layout.insets.leading * scale) < 0.001)
        #expect(abs(geometry.allowedArea.minY - layout.insets.top * scale) < 0.001)
        #expect(abs(geometry.allowedArea.maxY - (geometry.size.height - layout.insets.bottom * scale)) < 0.001)
        #expect(abs(geometry.maxTextWidth - layout.maxTextWidth * scale) < 0.001)
    }

    @Test func withoutADisplayTheGeometryIsSixteenByTen() {
        let geometry = PlacementPreview.Geometry(screen: nil)
        #expect(geometry.size.width == PlacementPreview.previewWidth)
        #expect(abs(geometry.size.width / geometry.size.height - 1.6) < 0.001)
        #expect(geometry.allowedArea.width > 0)
        #expect(geometry.allowedArea.height > 0)
    }

    @Test func theMarkerFontSizeIsScaledWithAMinimum() {
        #expect(PlacementPreview.markerFontSize(fontSize: 64, scale: 0.5) == 32)
        #expect(PlacementPreview.markerFontSize(fontSize: 12, scale: 0.1) == PlacementPreview.minimumMarkerFontSize)
    }

    // MARK: Hosting

    @Test(arguments: [true, false])
    func theHostedPreviewLaysOutWithAnIsolatedStore(hasScreen: Bool) {
        let preview = PlacementPreview(settings: makeStore(), screen: hasScreen ? main : nil)
        let hostingView = NSHostingView(rootView: preview)
        hostingView.frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width >= PlacementPreview.previewWidth)
        #expect(hostingView.fittingSize.height > 0)
    }

    // MARK: Drop

    @Test func draggingMovesTheMarkerByThePointerTranslation() {
        // The marker (100 × 20) in a 200 × 100 area has 100 × 80 points of free space.
        let dragged = PlacementPreview.draggedPlacement(
            from: TextPlacement(x: 0.5, y: 0.5),
            by: CGSize(width: 25, height: -20),
            markerSize: CGSize(width: 100, height: 20),
            in: CGSize(width: 200, height: 100)
        )

        #expect(dragged == TextPlacement(x: 0.75, y: 0.25))
    }

    @Test func draggingPastTheAreaStopsTheMarkerAtTheEdges() {
        let dragged = PlacementPreview.draggedPlacement(
            from: TextPlacement(x: 0.5, y: 0.5),
            by: CGSize(width: -500, height: 500),
            markerSize: CGSize(width: 100, height: 20),
            in: CGSize(width: 200, height: 100)
        )

        #expect(dragged == TextPlacement(x: 0, y: 1))
    }

    @Test func aMarkerAsWideAsTheAreaKeepsItsHorizontalPlacement() {
        let dragged = PlacementPreview.draggedPlacement(
            from: TextPlacement(x: 0.3, y: 0.5),
            by: CGSize(width: 40, height: 0),
            markerSize: CGSize(width: 200, height: 20),
            in: CGSize(width: 200, height: 100)
        )

        #expect(dragged == TextPlacement(x: 0.3, y: 0.5))
    }

    @Test func aDropWritesTheDraggedPlacementToTheStore() {
        let settings = makeStore()
        let preview = PlacementPreview(settings: settings, screen: main)

        preview.commitDrag(
            from: TextPlacement(x: 0.5, y: 0.5),
            by: CGSize(width: 25, height: -20),
            markerSize: CGSize(width: 100, height: 20),
            in: CGSize(width: 200, height: 100)
        )

        #expect(settings.textStyle.placement == TextPlacement(x: 0.75, y: 0.25))
        #expect(makeStore().textStyle.placement == TextPlacement(x: 0.75, y: 0.25))
    }

    // MARK: Cursor

    @Test func theCursorIsAnOpenHandOverTheMarkerAndAClosedHandWhileDragging() {
        #expect(PlacementPreview.cursor(isHovering: false, isDragging: false) == nil)
        #expect(PlacementPreview.cursor(isHovering: true, isDragging: false) == .openHand)
        #expect(PlacementPreview.cursor(isHovering: true, isDragging: true) == .closedHand)
        // At the edge of the area the marker stops while the pointer moves on; the drag still shows the closed hand.
        #expect(PlacementPreview.cursor(isHovering: false, isDragging: true) == .closedHand)
    }

    // MARK: Keyboard and VoiceOver

    @Test func arrowKeysMapToDirections() {
        #expect(PlacementPreview.direction(for: .upArrow) == .up)
        #expect(PlacementPreview.direction(for: .downArrow) == .down)
        #expect(PlacementPreview.direction(for: .leftArrow) == .left)
        #expect(PlacementPreview.direction(for: .rightArrow) == .right)
        #expect(PlacementPreview.direction(for: KeyEquivalent("a")) == nil)
    }

    @Test func movingWritesOneKeyboardStepToTheStore() {
        let settings = makeStore()
        let preview = PlacementPreview(settings: settings, screen: main)

        preview.move(.right)
        #expect(settings.textStyle.placement == TextPlacement.center.moved(.right))

        preview.move(.up)
        #expect(settings.textStyle.placement == TextPlacement.center.moved(.right).moved(.up))
        #expect(makeStore().textStyle.placement == settings.textStyle.placement)
    }

    @Test func movingStopsAtTheEdge() {
        let settings = makeStore()
        settings.textStyle.placement = TextPlacement(x: 0, y: 1)
        let preview = PlacementPreview(settings: settings, screen: main)

        preview.move(.left)
        preview.move(.down)

        #expect(settings.textStyle.placement == TextPlacement(x: 0, y: 1))
    }

    @Test func voiceOverReadsTheSpokenDescriptionOfTheStoredPlacement() {
        let settings = makeStore()
        settings.textStyle.placement = TextPlacement(x: 0, y: 0)
        let preview = PlacementPreview(settings: settings, screen: main)

        #expect(preview.accessibilityValueText == "oben links")
    }
}
