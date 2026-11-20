import Testing

@testable import TimePhraseEngine

/// Proves the engine package builds and its test target runs.
@Test func packageModuleIsLinked() {
    #expect(EnginePackage.moduleName == "TimePhraseEngine")
}
