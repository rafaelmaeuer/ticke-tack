import ServiceManagement

/// The `LoginItemService` backed by the main app's `SMAppService` registration (requirements 7.2, 7.3, 7.5).
@MainActor
struct SystemLoginItemService: LoginItemService {
    /// The main app's registration state, mapped from `SMAppService.mainApp.status`.
    var status: LoginItemStatus {
        Self.loginItemStatus(for: SMAppService.mainApp.status)
    }

    /// Registers the main app as a login item.
    ///
    /// - Throws: The `SMAppService` error when the registration fails.
    func register() throws {
        try SMAppService.mainApp.register()
    }

    /// Unregisters the main app as a login item.
    ///
    /// - Throws: The `SMAppService` error when the unregistration fails.
    func unregister() throws {
        try SMAppService.mainApp.unregister()
    }

    /// Opens System Settings › General › Login Items.
    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    /// Maps a ServiceManagement status to the app's status; unknown future cases count as not found.
    ///
    /// - Parameter status: The status reported by `SMAppService`.
    /// - Returns: The matching `LoginItemStatus`.
    nonisolated static func loginItemStatus(for status: SMAppService.Status) -> LoginItemStatus {
        switch status {
        case .enabled:
            .enabled
        case .notRegistered:
            .notRegistered
        case .requiresApproval:
            .requiresApproval
        case .notFound:
            .notFound
        @unknown default:
            .notFound
        }
    }
}
