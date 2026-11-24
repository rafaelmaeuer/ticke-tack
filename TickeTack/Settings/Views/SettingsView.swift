import SwiftUI

/// One tab of the settings window.
enum SettingsTab: CaseIterable, Hashable, Sendable {
    /// Font family, size, color and placement of the phrase.
    case design
    /// The language variant of the phrase.
    case language
    /// Monitor selection and launch at login.
    case general

    /// The German tab title.
    var title: String {
        switch self {
        case .design:
            String(localized: "Design")
        case .language:
            String(localized: "Sprache")
        case .general:
            String(localized: "Allgemein")
        }
    }

    /// The SF Symbol shown above the tab title.
    var systemImage: String {
        switch self {
        case .design:
            "textformat"
        case .language:
            "globe"
        case .general:
            "gearshape"
        }
    }
}

/// The settings window's tabs and their content: Design, Sprache and Allgemein (requirements 6.3, 8.1).
///
/// Not a view itself: ``SettingsWindowController`` builds the window and hosts the content of each tab in its own
/// toolbar tab. Every tab writes straight to the injected models.
@MainActor
enum SettingsView {
    /// The German window title.
    static let windowTitle = String(localized: "TickeTack Einstellungen")

    /// The fixed content width of the settings window in points.
    static let width: CGFloat = 480

    /// The tabs in display order.
    static let tabs = SettingsTab.allCases

    /// Builds the content of `tab` over the shared models, at the fixed window width.
    ///
    /// - Parameters:
    ///   - tab: The tab to build.
    ///   - settings: The persisted user settings the tab edits.
    ///   - loginItem: The launch-at-login state for the general tab.
    ///   - screenProvider: The source of the connected displays.
    ///   - fontResolver: Resolves the font families for the design tab.
    @ViewBuilder
    static func content(
        for tab: SettingsTab,
        settings: SettingsStore,
        loginItem: LoginItemModel,
        screenProvider: any ScreenProviding,
        fontResolver: FontResolver
    ) -> some View {
        Group {
            switch tab {
            case .design:
                DesignSettingsView(settings: settings, screenProvider: screenProvider, fontResolver: fontResolver)
            case .language:
                LanguageSettingsView(settings: settings)
            case .general:
                GeneralSettingsView(settings: settings, loginItem: loginItem, screenProvider: screenProvider)
            }
        }
        .frame(width: width)
    }
}
