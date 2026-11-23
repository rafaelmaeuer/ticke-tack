import SwiftUI

/// The phrase as drawn on one screen's desktop (requirements 1.3, 1.9, 4.5–4.7, 4.11).
///
/// The text uses the stored font and color, sits at the stored placement inside the screen's layout insets and
/// wraps at the layout's maximum text width, with its lines aligned from the placement. Everything except the text
/// is transparent. The view re-renders when the phrase or the text style changes, because it reads both observable
/// models in its body.
struct PhraseOverlayView: View {
    /// The name of the coordinate space that spans the whole overlay window.
    nonisolated static let coordinateSpaceName = "PhraseOverlay"

    /// The phrase of the current minute.
    let phrase: PhraseProvider
    /// The source of the text style.
    let settings: SettingsStore
    /// The insets and maximum text width of the screen this view is drawn on.
    let layout: OverlayLayout
    /// Resolves the stored font family.
    let fontResolver: FontResolver
    /// Called with the text's frame in ``coordinateSpaceName`` whenever it changes; used to verify the layout.
    var onTextFrameChange: ((CGRect) -> Void)?

    /// The styled phrase placed at the stored placement inside the layout insets.
    var body: some View {
        let style = settings.textStyle
        PlacementLayout(placement: style.placement) {
            Text(phrase.phrase)
                .font(fontResolver.font(family: style.fontFamily, size: style.fontSize))
                .foregroundStyle(style.color.color)
                .multilineTextAlignment(style.placement.textAlignment)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named(Self.coordinateSpaceName))
                } action: { frame in
                    onTextFrameChange?(frame)
                }
                .modifier(MaxWidth(maxWidth: layout.maxTextWidth))
                .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 1)
        }
        .padding(layout.insets)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(.named(Self.coordinateSpaceName))
        .accessibilityHidden(true)
    }
}

/// Limits the width proposed to the text to `maxWidth` while keeping the text's own size.
///
/// `frame(maxWidth:)` would grow to the full maximum width whenever more space is offered, so a short phrase would
/// sit centered in a wide box and the placement's x would have no visible effect.
private struct MaxWidth: ViewModifier {
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        MaxWidthLayout(maxWidth: maxWidth) { content }
    }
}

private struct MaxWidthLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        return subview.sizeThatFits(limited(proposal))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: limited(proposal))
    }

    private func limited(_ proposal: ProposedViewSize) -> ProposedViewSize {
        ProposedViewSize(width: min(proposal.width ?? maxWidth, maxWidth), height: proposal.height)
    }
}
