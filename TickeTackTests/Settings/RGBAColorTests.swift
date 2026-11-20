import Foundation
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies color clamping, the SwiftUI bridge and the JSON contract of `RGBAColor` (requirement 4.3).
@Suite struct RGBAColorTests {
    @Test func clampsComponentsToTheUnitRange() {
        let color = RGBAColor(red: -0.5, green: 1.5, blue: 0.25, opacity: 7)
        #expect(color == RGBAColor(red: 0, green: 1, blue: 0.25, opacity: 1))
        #expect(color.red == 0)
        #expect(color.green == 1)
        #expect(color.blue == 0.25)
        #expect(color.opacity == 1)
    }

    @Test func mapsNotANumberToZero() {
        let color = RGBAColor(red: .nan, green: .infinity, blue: -.infinity, opacity: .nan)
        #expect(color == RGBAColor(red: 0, green: 1, blue: 0, opacity: 0))
    }

    @Test func whiteIsOpaqueWhite() {
        #expect(RGBAColor.white == RGBAColor(red: 1, green: 1, blue: 1, opacity: 1))
    }

    @Test func survivesAJSONRoundTrip() throws {
        let color = RGBAColor(red: 0.2, green: 0.4, blue: 0.6, opacity: 0.8)
        let data = try JSONEncoder().encode(color)
        #expect(try JSONDecoder().decode(RGBAColor.self, from: data) == color)
    }

    @Test func decodesTheDocumentedJSONShape() throws {
        let json = Data(#"{"red":1,"green":1,"blue":1,"opacity":1}"#.utf8)
        #expect(try JSONDecoder().decode(RGBAColor.self, from: json) == .white)
    }

    @Test func clampsOutOfRangeValuesWhenDecoding() throws {
        let json = Data(#"{"red":2,"green":-1,"blue":0.5,"opacity":3}"#.utf8)
        let expected = RGBAColor(red: 1, green: 0, blue: 0.5, opacity: 1)
        #expect(try JSONDecoder().decode(RGBAColor.self, from: json) == expected)
    }

    @Test func rejectsJSONWithMissingComponents() {
        let json = Data(#"{"red":1,"green":1}"#.utf8)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(RGBAColor.self, from: json)
        }
    }

    @Test func survivesASwiftUIColorRoundTrip() {
        let original = RGBAColor(red: 0.25, green: 0.5, blue: 0.75, opacity: 0.5)
        let bridged = RGBAColor(original.color)
        #expect(abs(bridged.red - original.red) < 0.001)
        #expect(abs(bridged.green - original.green) < 0.001)
        #expect(abs(bridged.blue - original.blue) < 0.001)
        #expect(abs(bridged.opacity - original.opacity) < 0.001)
    }
}
