import SwiftUI

/// The phrase as drawn on one screen's desktop (requirements 1.3, 1.9, 4.4–4.7).
///
/// The text uses the stored font, color and position, stays inside the screen's layout insets and wraps at the
/// layout's maximum text width. Everything except the text is transparent. The view re-renders when the phrase or
/// the text style changes, because it reads both observable models in its body.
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

    /// The styled phrase placed at the stored position inside the layout insets.
    var body: some View {
        let style = settings.textStyle
        Text(phrase.phrase)
            .font(fontResolver.font(family: style.fontFamily, size: style.fontSize))
            .foregroundStyle(style.color.color)
            .multilineTextAlignment(style.position.textAlignment)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(Self.coordinateSpaceName))
            } action: { frame in
                onTextFrameChange?(frame)
            }
            .frame(maxWidth: layout.maxTextWidth, alignment: style.position.alignment)
            .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 1)
            .padding(layout.insets)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style.position.alignment)
            .coordinateSpace(.named(Self.coordinateSpaceName))
            .accessibilityHidden(true)
    }
}
