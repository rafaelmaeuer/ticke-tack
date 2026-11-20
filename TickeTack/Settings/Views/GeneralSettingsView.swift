import CoreGraphics
import SwiftUI

/// One entry of the monitor picker.
struct MonitorOption: Hashable, Identifiable, Sendable {
    /// The display ID of a single display, or `nil` for all displays.
    let id: CGDirectDisplayID?
    /// The German label shown in the picker and read by VoiceOver.
    let label: String
    /// Whether the entry is all displays or a currently connected display.
    let isConnected: Bool
}

/// The general tab: monitor selection and launch at login (requirements 3.1, 3.4, 3.8, 7.1, 7.4–7.6, 8.7).
///
/// The monitor picker writes straight to ``SettingsStore/monitorSelection``; a stored display that is not connected
/// stays selectable and is labelled as not connected. The launch-at-login toggle is driven by ``LoginItemModel``,
/// which reads the state from macOS. Login status and screens are re-read whenever the tab appears.
struct GeneralSettingsView: View {
    private let settings: SettingsStore
    private let loginItem: LoginItemModel
    private let screenProvider: any ScreenProviding

    /// Bumped on appear so the body re-reads the connected screens.
    @State private var screenRefreshCount = 0

    /// Creates the tab over `settings`, `loginItem` and the displays reported by `screenProvider`.
    init(settings: SettingsStore, loginItem: LoginItemModel, screenProvider: any ScreenProviding) {
        self.settings = settings
        self.loginItem = loginItem
        self.screenProvider = screenProvider
    }

    /// The picker entries: "Alle Monitore", one entry per connected screen, and a stored single display that is not
    /// connected, labelled as such (requirements 3.1, 3.4).
    static func monitorOptions(screens: [ScreenDescriptor], selection: MonitorSelection) -> [MonitorOption] {
        var options = [MonitorOption(id: nil, label: String(localized: "Alle Monitore"), isConnected: true)]
        options += screens.map { MonitorOption(id: $0.displayID, label: $0.name, isConnected: true) }
        if case let .display(id, name) = selection, !screens.contains(where: { $0.displayID == id }) {
            let label = String(localized: "\(name) (nicht verbunden)")
            options.append(MonitorOption(id: id, label: label, isConnected: false))
        }
        return options
    }

    /// The picker entries for the screens connected right now and the stored selection.
    var monitorOptions: [MonitorOption] {
        Self.monitorOptions(screens: screenProvider.screens(), selection: settings.monitorSelection)
    }

    /// The stored monitor selection keyed by display ID; `nil` is all displays.
    ///
    /// Choosing a display stores its current name so the label survives a disconnect.
    var monitorSelectionBinding: Binding<CGDirectDisplayID?> {
        Binding(
            get: {
                switch settings.monitorSelection {
                case .allDisplays:
                    return nil
                case let .display(id, _):
                    return id
                }
            },
            set: { newValue in
                guard let newValue else {
                    settings.monitorSelection = .allDisplays
                    return
                }
                if let screen = screenProvider.screens().first(where: { $0.displayID == newValue }) {
                    settings.monitorSelection = .display(id: screen.displayID, name: screen.name)
                }
            }
        )
    }

    /// The launch-at-login toggle; turning it on or off registers or unregisters through the login item model.
    var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { loginItem.isEnabled },
            set: { newValue in
                loginItem.setEnabled(newValue)
            }
        )
    }

    /// Whether the hint that macOS waits for approval in System Settings is shown (requirement 7.5).
    var isApprovalHintShown: Bool {
        loginItem.needsApproval
    }

    /// The error text after a failed toggle, or `nil` (requirement 7.6).
    var errorMessage: String? {
        loginItem.errorMessage
    }

    /// Re-reads the launch-at-login state from macOS (requirement 7.4).
    func handleAppear() {
        loginItem.refresh()
    }

    /// Opens the Login Items section of System Settings (requirement 7.5).
    func handleOpenSystemSettings() {
        loginItem.openSystemSettings()
    }

    /// The general form.
    var body: some View {
        Form {
            Section {
                Picker("Monitorauswahl", selection: monitorSelectionBinding) {
                    ForEach(monitorOptions) { option in
                        Text(verbatim: option.label).tag(option.id)
                    }
                }
                .id(screenRefreshCount)
            }
            Section {
                Toggle("TickeTack beim Anmelden öffnen", isOn: launchAtLoginBinding)
                if isApprovalHintShown {
                    approvalHint
                }
                if let errorMessage {
                    errorText(errorMessage)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            screenRefreshCount += 1
            handleAppear()
        }
        .onChange(of: loginItem.errorMessage) { _, newValue in
            if let newValue {
                AccessibilityNotification.Announcement(newValue).post()
            }
        }
    }

    private var approvalHint: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text("Das Öffnen beim Anmelden muss in den Systemeinstellungen erlaubt werden.")
            } icon: {
                Image(systemName: "info.circle")
                    .accessibilityHidden(true)
            }
            Button("Systemeinstellungen öffnen", action: handleOpenSystemSettings)
        }
    }

    private func errorText(_ message: String) -> some View {
        Label {
            Text(verbatim: message)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .accessibilityHidden(true)
        }
        .foregroundStyle(.red)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Fehler: \(message)"))
    }
}
