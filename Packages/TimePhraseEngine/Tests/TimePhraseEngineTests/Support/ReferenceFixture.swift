import Foundation

/// Captured output of the original app for one variant: every phrase it can show for each wall-clock minute.
struct ReferenceFixture: Decodable, Equatable {
    /// Failure to read a fixture from the test bundle.
    enum LoadError: Error, Equatable {
        /// No `Fixtures/<id>.json` resource exists in the test bundle.
        case missingResource(String)
    }

    /// Variant identifier the fixture was captured for, e.g. `de2`.
    let variant: String

    /// Sorted, unique phrases keyed by `HH:mm` for all 1440 minutes of the day.
    let phrases: [String: [String]]

    /// Loads the fixture of a variant from the bundled `Fixtures` resource directory.
    ///
    /// - Parameter variantID: Raw variant identifier, used as the fixture file name.
    /// - Returns: The decoded fixture.
    /// - Throws: ``LoadError/missingResource(_:)`` when the file is absent, or a decoding error.
    static func load(_ variantID: String) throws -> ReferenceFixture {
        guard
            let url = Bundle.module.url(forResource: variantID, withExtension: "json", subdirectory: "Fixtures")
        else {
            throw LoadError.missingResource(variantID)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ReferenceFixture.self, from: data)
    }
}
