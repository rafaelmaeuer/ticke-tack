import Foundation
import Observation
import os

/// The launch-at-login state shown in the settings window: toggle, approval hint and error text
/// (requirements 7.1–7.6).
///
/// macOS is the source of truth; the model never stores the state itself and never registers on its own, so launch
/// at login stays off until the user turns it on.
@MainActor @Observable
final class LoginItemModel {
    /// The registration state as last read from the service.
    private(set) var status: LoginItemStatus

    /// A short German error message after a failed toggle, or `nil` (requirement 7.6).
    private(set) var errorMessage: String?

    /// Whether the toggle shows launch at login as on; a registration waiting for approval counts as on.
    var isEnabled: Bool {
        status == .enabled || status == .requiresApproval
    }

    /// Whether macOS waits for the user's approval in System Settings (requirement 7.5).
    var needsApproval: Bool {
        status == .requiresApproval
    }

    @ObservationIgnored private let service: any LoginItemService
    @ObservationIgnored private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TickeTack",
        category: "LoginItemModel"
    )

    /// Creates a model that reads the current state from `service`.
    ///
    /// - Parameter service: The login item service; tests inject a fake.
    init(service: any LoginItemService) {
        self.service = service
        status = service.status
    }

    /// Re-reads the state macOS reports, including changes made in System Settings (requirement 7.4).
    ///
    /// A shown error message is kept.
    func refresh() {
        status = service.status
    }

    /// Registers or unregisters the app, then re-reads the actual state (requirements 7.2, 7.3, 7.6).
    ///
    /// - Parameter enabled: `true` to open the app at login, `false` to stop it.
    func setEnabled(_ enabled: Bool) {
        errorMessage = nil
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            logger.error("Login item change failed: \(error.localizedDescription, privacy: .public)")
            let message = String(localized: "Anmeldeobjekt konnte nicht geändert werden.")
            errorMessage = "\(message) \(error.localizedDescription)"
        }
        refresh()
    }

    /// Opens the Login Items section of System Settings so the user can approve the app (requirement 7.5).
    func openSystemSettings() {
        service.openSystemSettings()
    }
}
