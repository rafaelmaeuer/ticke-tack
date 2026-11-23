import CoreGraphics
import SwiftUI

/// Places its single subview at a ``TextPlacement`` inside its bounds (requirements 4.5, 4.11).
///
/// Both the overlay and the settings preview use it, so the preview matches the phrase on the wallpaper.
struct PlacementLayout: Layout {
    /// Where the subview sits inside the bounds.
    let placement: TextPlacement

    /// Origin of a subview of `size` inside `bounds`: `bounds.origin + (bounds.size - size) × (x, y)`.
    ///
    /// A subview larger than the bounds is pinned to the bounds' origin on that axis.
    static func origin(for size: CGSize, in bounds: CGRect, placement: TextPlacement) -> CGPoint {
        let freeWidth = max(bounds.width - size.width, 0)
        let freeHeight = max(bounds.height - size.height, 0)
        return CGPoint(
            x: bounds.minX + freeWidth * placement.x,
            y: bounds.minY + freeHeight * placement.y
        )
    }

    /// Takes all the space offered.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    /// Proposes the bounds' size to the subview, so text wraps at its own maximum width, and places it at the
    /// placement.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        let subviewProposal = ProposedViewSize(bounds.size)
        let size = subview.sizeThatFits(subviewProposal)
        let origin = Self.origin(for: size, in: bounds, placement: placement)
        subview.place(at: origin, anchor: .topLeading, proposal: subviewProposal)
    }
}
