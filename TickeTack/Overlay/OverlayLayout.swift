import CoreGraphics
import SwiftUI

/// Where the phrase may be drawn inside an overlay window that covers a screen's full frame (requirements 4.5, 4.6).
///
/// The insets are window-local: they keep the phrase inside the screen's visible frame, outside the menu bar and
/// Dock areas, with an extra ``margin`` on every edge.
struct OverlayLayout: Equatable {
    /// The distance between the phrase and every edge of the visible frame, in points.
    static let margin: CGFloat = 48

    /// The padding from the window frame (equal to the screen frame) to the phrase area.
    let insets: EdgeInsets

    /// The widest the phrase may be before it wraps; never negative.
    let maxTextWidth: CGFloat

    /// Computes the layout for one screen from its frame and visible frame.
    init(screen: ScreenDescriptor) {
        let frame = screen.frame
        let visibleFrame = screen.visibleFrame
        let margin = Self.margin
        insets = EdgeInsets(
            top: frame.maxY - visibleFrame.maxY + margin,
            leading: visibleFrame.minX - frame.minX + margin,
            bottom: visibleFrame.minY - frame.minY + margin,
            trailing: frame.maxX - visibleFrame.maxX + margin
        )
        maxTextWidth = max(visibleFrame.width - 2 * margin, 0)
    }
}
