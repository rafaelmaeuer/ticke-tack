import Testing

import TimePhraseEngine

@testable import TickeTack

/// Proves the project wiring: the hosted test bundle imports the app module and reaches the engine package
/// through the host app (requirements 9.1, 9.5).
@MainActor @Suite struct ProjectSmokeTests {
    @Test func engineModuleIsReachableFromTheTestTarget() {
        #expect(VariantCatalog.info(for: .de2) != nil)
    }

    @Test func appModuleIsReachableFromTheTestTarget() {
        #expect(TickeTackApp.menuBarTitle == "TickeTack")
    }
}
