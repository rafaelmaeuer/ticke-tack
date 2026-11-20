/// The launch-at-login registration state of the app, mirroring `SMAppService.Status` (requirement 7).
enum LoginItemStatus: Sendable, Equatable {
    /// Registered and allowed to launch at login.
    case enabled
    /// Not registered.
    case notRegistered
    /// Registered but waiting for the user's approval in System Settings.
    case requiresApproval
    /// The service could not be found.
    case notFound
}
