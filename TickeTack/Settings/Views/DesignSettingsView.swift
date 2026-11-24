import SwiftUI

/// The design tab: font family, size, color and placement of the phrase (requirements 4.1–4.4, 4.7, 4.10, 4.12, 8.4,
/// 8.7).
///
/// Every control writes straight to ``SettingsStore/textStyle``; there is no save step. The store clamps the size.
/// The "Position" row previews the first display that shows the phrase; displays are re-read when the tab appears.
struct DesignSettingsView: View {
    /// The installed font families offered after the bundled default and the system font, read once when the tab is
    /// created.
    let fontFamilies: [String]

    private let settings: SettingsStore
    private let screenProvider: any ScreenProviding
    private let fontResolver: FontResolver

    /// Bumped on appear so the body re-reads the connected screens.
    @State private var screenRefreshCount = 0

    /// Creates the tab over `settings`, previewing a display reported by `screenProvider` and listing the families
    /// installed according to `fontResolver`.
    init(settings: SettingsStore, screenProvider: any ScreenProviding, fontResolver: FontResolver = FontResolver()) {
        self.settings = settings
        self.screenProvider = screenProvider
        self.fontResolver = fontResolver
        fontFamilies = fontResolver.availableFamilies()
    }

    /// The display shown in the placement preview for the stored monitor selection, or `nil` without displays.
    var previewScreen: ScreenDescriptor? {
        PlacementPreview.previewScreen(selection: settings.monitorSelection, screens: screenProvider.screens())
    }

    /// The picker entries after "Raleway Thin (Standard)" and "Systemschrift": the installed families, plus a stored
    /// family that is no longer installed so the picker can still show the current choice.
    ///
    /// The reserved ``FontResolver/systemFontFamily`` value already has its own entry and is never listed again.
    static func familyOptions(installed: [String], stored: String?) -> [String] {
        guard let stored, stored != FontResolver.systemFontFamily, !installed.contains(stored) else {
            return installed
        }
        return installed + [stored]
    }

    /// The stored font family; `nil` is the bundled Raleway Thin and ``FontResolver/systemFontFamily`` the system font.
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

    /// The design form.
    var body: some View {
        Form {
            Picker("Schrift", selection: fontFamilyBinding) {
                Text("Raleway Thin (Standard)").tag(String?.none)
                Text("Systemschrift").tag(String?.some(FontResolver.systemFontFamily))
                ForEach(
                    Self.familyOptions(installed: fontFamilies, stored: settings.textStyle.fontFamily),
                    id: \.self
                ) { family in
                    Text(family).tag(String?.some(family))
                }
            }
            sizeRow
            ColorPicker("Textfarbe", selection: colorBinding, supportsOpacity: true)
            positionRow
        }
        .formStyle(.grouped)
        .onAppear {
            screenRefreshCount += 1
        }
    }

    private var positionRow: some View {
        LabeledContent {
            PlacementPreview(settings: settings, screen: previewScreen, fontResolver: fontResolver)
                .id(screenRefreshCount)
        } label: {
            // The preview itself is the VoiceOver element labelled "Position"; the visible label is not read twice.
            Text("Position")
                .accessibilityHidden(true)
        }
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
