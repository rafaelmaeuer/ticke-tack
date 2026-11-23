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

/// The settings window content: the tabs Design, Sprache and Allgemein (requirements 6.3, 8.1).
///
/// The container only arranges the tabs; every tab writes straight to the injected models.
struct SettingsView: View {
    /// The German window title.
    static let windowTitle = String(localized: "TickeTack Einstellungen")

    /// The fixed content width of the settings window in points.
    static let width: CGFloat = 480

    /// The tabs in display order.
    static let tabs = SettingsTab.allCases

    private let settings: SettingsStore
    private let loginItem: LoginItemModel
    private let screenProvider: any ScreenProviding
    private let fontResolver: FontResolver

    /// Creates the window content over the shared models.
    init(
        settings: SettingsStore,
        loginItem: LoginItemModel,
        screenProvider: any ScreenProviding,
        fontResolver: FontResolver = FontResolver()
    ) {
        self.settings = settings
        self.loginItem = loginItem
        self.screenProvider = screenProvider
        self.fontResolver = fontResolver
    }

    /// The tab view.
    var body: some View {
        TabView {
            ForEach(Self.tabs, id: \.self) { tab in
                content(for: tab)
                    .tabItem {
                        Label(tab.title, systemImage: tab.systemImage)
                    }
            }
        }
        .frame(width: Self.width)
        .navigationTitle(Self.windowTitle)
    }

    @ViewBuilder
    private func content(for tab: SettingsTab) -> some View {
        switch tab {
        case .design:
            DesignSettingsView(settings: settings, screenProvider: screenProvider, fontResolver: fontResolver)
        case .language:
            LanguageSettingsView(settings: settings)
        case .general:
            GeneralSettingsView(settings: settings, loginItem: loginItem, screenProvider: screenProvider)
        }
    }
}
