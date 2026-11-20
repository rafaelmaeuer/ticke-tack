import Foundation
import Testing
import TimePhraseEngine

/// Proves the public identity types through the public API only (requirements 5.5, 6.2).
@Suite struct VariantIdentityTests {
    @Test(arguments: [
        (VariantID.de, "de"),
        (VariantID.de2, "de2"),
        (VariantID.de3, "de3"),
        (VariantID.de4, "de4"),
        (VariantID.de5, "de5"),
        (VariantID.de6, "de6"),
        (VariantID.de7, "de7"),
    ])
    func constantsCarryTheOriginalCodes(id: VariantID, code: String) {
        #expect(id.rawValue == code)
        #expect(id == VariantID(rawValue: code))
        #expect(id.description == code)
    }

    @Test func constantsAreDistinct() {
        let all: Set<VariantID> = [.de, .de2, .de3, .de4, .de5, .de6, .de7]

        #expect(all.count == 7)
    }

    @Test func unknownRawValueIsKeptVerbatim() {
        let id = VariantID(rawValue: "xx-unknown")

        #expect(id.rawValue == "xx-unknown")
        #expect(id != .de)
    }

    @Test func encodesAsSingleJSONString() throws {
        let data = try JSONEncoder().encode(VariantID.de7)

        #expect(String(decoding: data, as: UTF8.self) == "\"de7\"")
    }

    @Test func encodesAsSingleStringInsideContainers() throws {
        let data = try JSONEncoder().encode(["selected": VariantID.de5])

        #expect(String(decoding: data, as: UTF8.self) == "{\"selected\":\"de5\"}")
    }

    @Test func decodesFromSingleJSONString() throws {
        let id = try JSONDecoder().decode(VariantID.self, from: Data("\"de3\"".utf8))

        #expect(id == .de3)
    }

    @Test func decodesUnknownCodeWithoutFailing() throws {
        let id = try JSONDecoder().decode(VariantID.self, from: Data("\"fr\"".utf8))

        #expect(id.rawValue == "fr")
    }

    @Test func rejectsNonStringPayload() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(VariantID.self, from: Data("{\"rawValue\":\"de\"}".utf8))
        }
    }

    @Test func roundTripsThroughPropertyList() throws {
        let data = try PropertyListEncoder().encode([VariantID.de6])
        let decoded = try PropertyListDecoder().decode([VariantID].self, from: data)

        #expect(decoded == [.de6])
    }

    @Test func unknownVariantErrorCarriesTheIdentifier() {
        let error = PhraseError.unknownVariant(VariantID(rawValue: "zz"))

        guard case .unknownVariant(let id) = error else {
            Issue.record("Expected unknownVariant")
            return
        }
        #expect(id.rawValue == "zz")
        #expect(error == .unknownVariant(VariantID(rawValue: "zz")))
        #expect(error != .unknownVariant(.de))
    }

    @Test func unknownVariantErrorIsThrowableTyped() {
        func failing() throws(PhraseError) {
            throw .unknownVariant(.de4)
        }

        #expect(throws: PhraseError.unknownVariant(.de4)) {
            try failing()
        }
    }

    @Test func identityTypesAreSendable() async {
        let id = VariantID.de2
        let error = PhraseError.unknownVariant(id)
        let result = await Task.detached { (id, error) }.value

        #expect(result.0 == .de2)
        #expect(result.1 == .unknownVariant(.de2))
    }
}
