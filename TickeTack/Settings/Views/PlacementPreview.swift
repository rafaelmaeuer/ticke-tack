import AppKit
import SwiftUI

import TimePhraseEngine

/// A scaled preview of one display on which the user places the phrase (requirements 4.4, 4.10, 4.12, 8.7).
///
/// The preview shows the display's aspect ratio with its menu bar and Dock areas dimmed and the allowed phrase area
/// outlined. The marker is the selected variant's sample phrase in the stored font, size and color, placed and
/// wrapped like the phrase on the wallpaper. Grabbing the marker and dragging it moves it with the pointer inside
/// the allowed area and stores the placement once on drop, so the wallpaper phrase moves on drop and not during the drag. With keyboard focus the
/// arrow keys move the stored placement one step; VoiceOver reads it as one adjustable "Position" element.
struct PlacementPreview: View {
    /// The scaled sizes and rectangles of the preview, in preview points with the origin at the top leading corner.
    struct Geometry: Equatable {
        /// Preview points per display point.
        let scale: CGFloat
        /// The size of the whole preview.
        let size: CGSize
        /// The area the phrase may be placed in: the visible frame minus the overlay margin.
        let allowedArea: CGRect
        /// The width at which the marker wraps, scaled from the overlay's maximum text width.
        let maxTextWidth: CGFloat
        /// The menu bar and Dock areas: the parts of the frame outside the visible frame.
        let dimmedBands: [CGRect]

        /// Scales `screen` to ``PlacementPreview/previewWidth``; `nil` or an empty frame uses the 16:10 fallback.
        init(screen: ScreenDescriptor?) {
            let screen = Self.usableScreen(screen)
            let frame = screen.frame
            let visibleFrame = screen.visibleFrame
            let layout = OverlayLayout(screen: screen)
            let scale = PlacementPreview.previewWidth / frame.width
            let size = CGSize(width: frame.width * scale, height: frame.height * scale)

            let insets = layout.insets
            allowedArea = CGRect(
                x: insets.leading * scale,
                y: insets.top * scale,
                width: max(size.width - (insets.leading + insets.trailing) * scale, 0),
                height: max(size.height - (insets.top + insets.bottom) * scale, 0)
            )

            let top = max(frame.maxY - visibleFrame.maxY, 0) * scale
            let bottom = max(visibleFrame.minY - frame.minY, 0) * scale
            let leading = max(visibleFrame.minX - frame.minX, 0) * scale
            let trailing = max(frame.maxX - visibleFrame.maxX, 0) * scale
            let middleHeight = max(size.height - top - bottom, 0)
            dimmedBands = [
                CGRect(x: 0, y: 0, width: size.width, height: top),
                CGRect(x: 0, y: size.height - bottom, width: size.width, height: bottom),
                CGRect(x: 0, y: top, width: leading, height: middleHeight),
                CGRect(x: size.width - trailing, y: top, width: trailing, height: middleHeight),
            ]
            .filter { $0.width > 0 && $0.height > 0 }

            self.scale = scale
            self.size = size
            maxTextWidth = layout.maxTextWidth * scale
        }

        private static func usableScreen(_ screen: ScreenDescriptor?) -> ScreenDescriptor {
            guard let screen, !screen.frame.isEmpty else { return PlacementPreview.fallbackScreen }
            return screen
        }
    }

    /// The width of the preview in points.
    nonisolated static let previewWidth: CGFloat = 260

    /// The smallest font size of the marker, so a small phrase stays readable in the preview.
    nonisolated static let minimumMarkerFontSize: Double = 6

    /// A 16:10 display with a menu bar, previewed when no display is connected.
    nonisolated static let fallbackScreen = ScreenDescriptor(
        displayID: 0,
        name: "",
        frame: CGRect(x: 0, y: 0, width: 1_440, height: 900),
        visibleFrame: CGRect(x: 0, y: 0, width: 1_440, height: 876),
        isMain: true
    )

    private static let allowedAreaSpace = "PlacementPreviewAllowedArea"
    private static let cornerRadius: CGFloat = 6

    private let settings: SettingsStore
    private let screen: ScreenDescriptor?
    private let fontResolver: FontResolver

    /// The placement while a drag is in progress; `nil` shows the stored placement.
    @State private var dragPlacement: TextPlacement?
    /// The stored placement when the current drag started.
    @State private var dragStart: TextPlacement?
    /// The marker's size in preview points, measured after layout.
    @State private var markerSize: CGSize = .zero
    @FocusState private var isFocused: Bool
    /// Whether the pointer is over the marker.
    @State private var isHoveringMarker = false
    /// The cursor this view pushed onto the cursor stack, so it pops exactly what it pushed.
    @State private var shownCursor: MarkerCursor?

    /// The pointer shapes the marker shows.
    enum MarkerCursor: Equatable {
        /// An open hand: the marker can be grabbed.
        case openHand
        /// A closed hand: the marker is grabbed and moves with the pointer.
        case closedHand

        fileprivate var nsCursor: NSCursor {
            switch self {
            case .openHand: return .openHand
            case .closedHand: return .closedHand
            }
        }
    }

    /// Creates a preview of `screen` over `settings`; a `nil` screen shows a 16:10 fallback display.
    init(settings: SettingsStore, screen: ScreenDescriptor?, fontResolver: FontResolver = FontResolver()) {
        self.settings = settings
        self.screen = screen
        self.fontResolver = fontResolver
    }

    /// The display to preview: the first display that shows the phrase for `selection`, or `nil` without displays.
    static func previewScreen(selection: MonitorSelection, screens: [ScreenDescriptor]) -> ScreenDescriptor? {
        ScreenSelection.targets(for: selection, in: screens).first
    }

    /// The marker's font size: the phrase's size scaled to the preview, at least ``minimumMarkerFontSize``.
    static func markerFontSize(fontSize: Double, scale: CGFloat) -> Double {
        max(fontSize * Double(scale), minimumMarkerFontSize)
    }

    /// The placement after dragging the marker by `translation`, clamped to the allowed area (requirement 4.10).
    ///
    /// The marker moves with the pointer: its origin shifts by the translation inside the free space left by
    /// `markerSize` in `areaSize`. An axis without free space keeps the starting placement.
    static func draggedPlacement(
        from start: TextPlacement,
        by translation: CGSize,
        markerSize: CGSize,
        in areaSize: CGSize
    ) -> TextPlacement {
        let freeWidth = max(areaSize.width - markerSize.width, 0)
        let freeHeight = max(areaSize.height - markerSize.height, 0)
        let x = freeWidth > 0 ? (start.x * freeWidth + translation.width) / freeWidth : start.x
        let y = freeHeight > 0 ? (start.y * freeHeight + translation.height) / freeHeight : start.y
        return TextPlacement(x: x, y: y)
    }

    /// The cursor over the marker: a closed hand while it is grabbed, an open hand while the pointer is over it,
    /// otherwise `nil` for the normal arrow. The drag wins, because the pointer can leave the marker at an edge.
    static func cursor(isHovering: Bool, isDragging: Bool) -> MarkerCursor? {
        if isDragging {
            return .closedHand
        }
        return isHovering ? .openHand : nil
    }

    /// The direction an arrow key moves the marker, or `nil` for any other key.
    static func direction(for key: KeyEquivalent) -> TextPlacement.MoveDirection? {
        switch key {
        case .upArrow: return .up
        case .downArrow: return .down
        case .leftArrow: return .left
        case .rightArrow: return .right
        default: return nil
        }
    }

    /// Stores the placement where the marker was dropped after a drag (requirement 4.4).
    func commitDrag(from start: TextPlacement, by translation: CGSize, markerSize: CGSize, in areaSize: CGSize) {
        settings.textStyle.placement = Self.draggedPlacement(
            from: start,
            by: translation,
            markerSize: markerSize,
            in: areaSize
        )
    }

    /// Moves the stored placement one keyboard step in `direction`; it stops at the edges (requirement 4.12).
    func move(_ direction: TextPlacement.MoveDirection) {
        settings.textStyle.placement = settings.textStyle.placement.moved(direction)
    }

    /// The VoiceOver value: the stored placement in words, for example "oben links" (requirement 4.12).
    var accessibilityValueText: String {
        settings.textStyle.placement.spokenDescription
    }

    /// The preview with its draggable marker.
    var body: some View {
        let geometry = Geometry(screen: screen)
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: [Color(red: 0.24, green: 0.33, blue: 0.47), Color(red: 0.10, green: 0.14, blue: 0.24)],
                startPoint: .top,
                endPoint: .bottom
            )
            ForEach(Array(geometry.dimmedBands.enumerated()), id: \.offset) { _, band in
                Rectangle()
                    .fill(.black.opacity(0.4))
                    .frame(width: band.width, height: band.height)
                    .offset(x: band.minX, y: band.minY)
            }
            allowedArea(geometry)
                .offset(x: geometry.allowedArea.minX, y: geometry.allowedArea.minY)
        }
        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Self.cornerRadius)
                .strokeBorder(.separator)
        }
        // While the marker is held at an edge the pointer can leave it; the whole preview keeps the closed hand.
        .modifier(GrabPointer(isDragging: true, isActive: dragStart != nil))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Position"))
        .accessibilityValue(Text(verbatim: accessibilityValueText))
        .accessibilityHint(Text("Mit den Pfeiltasten verschieben"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: move(.right)
            case .decrement: move(.left)
            @unknown default: break
            }
        }
        .accessibilityAction(named: Text("Nach oben")) { move(.up) }
        .accessibilityAction(named: Text("Nach unten")) { move(.down) }
        .focusable()
        .focused($isFocused)
        // The system focus ring would frame the whole preview; focus is shown on the dashed area instead.
        .focusEffectDisabled()
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            guard let direction = Self.direction(for: press.key) else { return .ignored }
            move(direction)
            return .handled
        }
    }

    private var samplePhrase: String {
        VariantCatalog.info(for: settings.variant)?.samplePhrase ?? ""
    }

    private func allowedArea(_ geometry: Geometry) -> some View {
        let style = settings.textStyle
        let placement = dragPlacement ?? style.placement
        let areaSize = geometry.allowedArea.size
        let fontSize = Self.markerFontSize(fontSize: style.fontSize, scale: geometry.scale)
        return PlacementLayout(placement: placement) {
            MaxWidthLayout(maxWidth: geometry.maxTextWidth) {
                Text(verbatim: samplePhrase)
                    .font(fontResolver.font(family: style.fontFamily, size: fontSize))
                    .foregroundStyle(style.color.color)
                    .multilineTextAlignment(placement.textAlignment)
            }
            .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 0.5)
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                markerSize = size
            }
            .contentShape(Rectangle())
            .modifier(GrabPointer(isDragging: dragStart != nil, isActive: true))
            // High priority: inside the design tab's form the row's own gesture otherwise takes the drag.
            .highPriorityGesture(markerDrag(in: areaSize))
            .onHover { isHovering in
                isHoveringMarker = isHovering
                updateCursor()
            }
            .onDisappear {
                isHoveringMarker = false
                dragStart = nil
                updateCursor()
            }
        }
        .frame(width: areaSize.width, height: areaSize.height)
        .background {
            Rectangle()
                .strokeBorder(
                    isFocused ? Color.accentColor : .white.opacity(0.7),
                    style: StrokeStyle(lineWidth: isFocused ? 1.5 : 1, dash: [4, 3])
                )
        }
        .coordinateSpace(.named(Self.allowedAreaSpace))
    }

    /// Drags the marker with the pointer; the store is written once, on drop. A press without movement already
    /// counts as a grab, so the closed hand shows as soon as the marker is clicked.
    private func markerDrag(in areaSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.allowedAreaSpace))
            .onChanged { value in
                let start = dragStart ?? settings.textStyle.placement
                dragStart = start
                isFocused = true
                updateCursor()
                dragPlacement = Self.draggedPlacement(
                    from: start,
                    by: value.translation,
                    markerSize: markerSize,
                    in: areaSize
                )
            }
            .onEnded { value in
                commitDrag(
                    from: dragStart ?? settings.textStyle.placement,
                    by: value.translation,
                    markerSize: markerSize,
                    in: areaSize
                )
                dragStart = nil
                dragPlacement = nil
                updateCursor()
            }
    }

    /// Shows the cursor for the current hover and drag state on macOS 14, popping only a cursor this view pushed.
    private func updateCursor() {
        // macOS 15 and later use SwiftUI's pointer style (see GrabPointer); a pushed cursor would fight it.
        guard #unavailable(macOS 15) else {
            return
        }
        let wanted = Self.cursor(isHovering: isHoveringMarker, isDragging: dragStart != nil)
        guard wanted != shownCursor else {
            return
        }
        if shownCursor != nil {
            NSCursor.pop()
        }
        wanted?.nsCursor.push()
        shownCursor = wanted
    }
}

/// Shows the open hand over the marker and the closed hand while it is dragged, through SwiftUI's pointer style.
///
/// A cursor pushed from `onHover` is reset on the next mouse move by the text's own interaction view, so on
/// macOS 15 and later the pointer style is used instead; macOS 14 keeps the pushed cursor as a fallback.
private struct GrabPointer: ViewModifier {
    let isDragging: Bool
    /// Whether the style applies at all; an inactive modifier leaves the pointer to the views inside.
    let isActive: Bool

    func body(content: Content) -> some View {
        if #available(macOS 15, *) {
            content.pointerStyle(isActive ? (isDragging ? .grabActive : .grabIdle) : nil)
        } else {
            content
        }
    }
}
