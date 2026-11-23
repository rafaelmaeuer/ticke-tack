import SwiftUI

/// Limits the width proposed to its single subview to ``maxWidth`` while keeping the subview's own size.
///
/// `frame(maxWidth:)` would grow to the full maximum width whenever more space is offered, so a short phrase would
/// sit centered in a wide box and the placement's x would have no visible effect. The overlay and the settings
/// preview both wrap the phrase with this layout, so the preview wraps like the wallpaper.
struct MaxWidthLayout: Layout {
    /// The widest width proposed to the subview.
    let maxWidth: CGFloat

    /// The subview's size for the proposal narrowed to ``maxWidth``.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        return subview.sizeThatFits(limited(proposal))
    }

    /// Places the subview at the bounds' origin with the narrowed proposal.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: limited(proposal))
    }

    private func limited(_ proposal: ProposedViewSize) -> ProposedViewSize {
        ProposedViewSize(width: min(proposal.width ?? maxWidth, maxWidth), height: proposal.height)
    }
}
