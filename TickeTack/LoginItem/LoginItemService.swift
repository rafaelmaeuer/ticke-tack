/// The launch-at-login registration of the app, so the login item model can run against a fake in tests
/// (requirements 7.2, 7.3, 7.5).
@MainActor
protocol LoginItemService {
    /// The registration state as macOS currently reports it; read again on every access.
    var status: LoginItemStatus { get }

    /// Registers the app to open at login.
    ///
    /// - Throws: The system error when the registration fails.
    func register() throws

    /// Unregisters the app from opening at login.
    ///
    /// - Throws: The system error when the unregistration fails.
    func unregister() throws

    /// Opens the Login Items section of System Settings, where the user approves login items.
    func openSystemSettings()
}
