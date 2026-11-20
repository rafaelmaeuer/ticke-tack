/// A source of the currently connected displays, so overlay logic can run against fake screens in tests.
@MainActor
protocol ScreenProviding {
    /// Returns a snapshot of the connected displays; the main display is marked `isMain`.
    func screens() -> [ScreenDescriptor]
}
