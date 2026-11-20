import Foundation
import Testing

/// An isolated, emptied user-defaults domain for one test; the domain is emptied again when the helper is released.
///
/// Tests never touch `UserDefaults.standard`. Each suite type passes its own fixed suite name and is marked
/// `.serialized`, so no two tests share a domain at the same time. Because the name is stable, at most one emptied
/// domain file per suite type remains in `~/Library/Preferences` (the preferences daemon recreates it after removal).
/// Keep the helper alive for the whole test (for example as a stored property of the suite).
final class TestDefaults {
    /// The fixed suite name of this domain.
    let suiteName: String
    /// The isolated defaults to inject into the code under test.
    let defaults: UserDefaults

    /// Opens the domain named `suiteName` and removes everything stored in it.
    ///
    /// - Parameter suiteName: A fixed name used only by one `.serialized` suite type.
    /// - Throws: A test failure if the system refuses to create the suite.
    init(suiteName: String) throws {
        self.suiteName = suiteName
        defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    deinit {
        defaults.removePersistentDomain(forName: suiteName)
    }
}
