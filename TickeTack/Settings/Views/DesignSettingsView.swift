import SwiftUI

/// The design tab: font family, size, color and position of the phrase (requirements 4.1–4.4, 4.7, 8.4, 8.7).
///
/// Every control writes straight to ``SettingsStore/textStyle``; there is no save step. The store clamps the size.
struct DesignSettingsView: View {
    /// The installed font families offered next to the system font, read once when the tab is created.
    let fontFamilies: [String]

    private let settings: SettingsStore

    /// Creates the tab over `settings`, listing the families installed according to `fontResolver`.
    init(settings: SettingsStore, fontResolver: FontResolver = FontResolver()) {
        self.settings = settings
        fontFamilies = fontResolver.availableFamilies()
    }

    /// The picker entries after "Systemschrift": the installed families, plus a stored family that is no longer
    /// installed so the picker can still show the current choice.
    static func familyOptions(installed: [String], stored: String?) -> [String] {
        guard let stored, !installed.contains(stored) else {
            return installed
        }
        return installed + [stored]
    }

    /// The stored font family; `nil` is the system font.
    var fontFamilyBinding: Binding<String?> {
        Binding(
            get: { settings.textStyle.fontFamily },
            set: { settings.textStyle.fontFamily = $0 }
        )
    }

    /// The stored font size in whole points; out-of-range values are clamped by the style.
    ///
    /// Rounding happens here instead of through the slider's `step`, because a stepped macOS slider draws one tick
    /// mark per step, which over 189 steps shows as a dense line under the track.
    var fontSizeBinding: Binding<Double> {
        Binding(
            get: { settings.textStyle.fontSize },
            set: { settings.textStyle.fontSize = $0.rounded() }
        )
    }

    /// The stored text color including opacity.
    var colorBinding: Binding<Color> {
        Binding(
            get: { settings.textStyle.color.color },
            set: { settings.textStyle.color = RGBAColor($0) }
        )
    }

    /// The stored text position.
    var positionBinding: Binding<TextPosition> {
        Binding(
            get: { settings.textStyle.position },
            set: { settings.textStyle.position = $0 }
        )
    }

    /// The design form.
    var body: some View {
        Form {
            Picker("Schrift", selection: fontFamilyBinding) {
                Text("Systemschrift").tag(String?.none)
                ForEach(
                    Self.familyOptions(installed: fontFamilies, stored: settings.textStyle.fontFamily),
                    id: \.self
                ) { family in
                    Text(family).tag(String?.some(family))
                }
            }
            sizeRow
            ColorPicker("Textfarbe", selection: colorBinding, supportsOpacity: true)
            PositionPicker("Position", selection: positionBinding)
        }
        .formStyle(.grouped)
    }

    private var sizeRow: some View {
        let size = Int(settings.textStyle.fontSize)
        return LabeledContent {
            HStack {
                Slider(value: fontSizeBinding, in: TextStyle.sizeRange)
                    .labelsHidden()
                    .accessibilityLabel(Text("Schriftgröße"))
                    .accessibilityValue(Text("\(size) Punkt"))
                Text("\(size) pt")
                    .monospacedDigit()
                    .frame(minWidth: 48, alignment: .trailing)
                    .accessibilityHidden(true)
                Stepper("Schriftgröße", value: fontSizeBinding, in: TextStyle.sizeRange, step: 1)
                    .labelsHidden()
                    .accessibilityValue(Text("\(size) Punkt"))
            }
        } label: {
            Text("Schriftgröße")
        }
    }
}
