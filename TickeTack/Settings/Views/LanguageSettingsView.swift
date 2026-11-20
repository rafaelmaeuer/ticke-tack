import SwiftUI
import TimePhraseEngine

/// The language tab: every engine variant with its display name and sample phrase (requirements 5.1–5.3, 5.5, 8.7).
///
/// Selecting a row writes straight to ``SettingsStore/variant``; there is no save step. Variants that share a display
/// name are told apart by their sample phrase, both on screen and in the VoiceOver label. The selected row shows a
/// checkmark and carries the selected trait, so the selection is not conveyed by color alone. The list takes
/// keyboard focus and the arrow keys move the selection.
struct LanguageSettingsView: View {
    /// The rows in engine order.
    let variants: [VariantInfo] = VariantCatalog.all

    private let settings: SettingsStore

    /// Creates the tab over `settings`.
    init(settings: SettingsStore) {
        self.settings = settings
    }

    /// The VoiceOver label of a row: display name and sample phrase.
    static func accessibilityLabel(for variant: VariantInfo) -> String {
        "\(variant.displayName), \(variant.samplePhrase)"
    }

    /// The stored variant; clearing the selection keeps the stored value.
    var selectionBinding: Binding<VariantID?> {
        Binding(
            get: { settings.variant },
            set: { newValue in
                guard let newValue else {
                    return
                }
                settings.variant = newValue
            }
        )
    }

    /// The variant list.
    var body: some View {
        List(variants, selection: selectionBinding) { variant in
            row(for: variant, isSelected: variant.id == settings.variant)
        }
        .frame(minWidth: 320, minHeight: 280)
    }

    private func row(for variant: VariantInfo, isSelected: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: variant.displayName)
                    .bold()
                Text(verbatim: variant.samplePhrase)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark")
                .opacity(isSelected ? 1 : 0)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.accessibilityLabel(for: variant)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
