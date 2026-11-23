import CoreGraphics
import Foundation
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the free phrase placement: clamping, legacy mapping, point mapping, keyboard steps, alignment and the
/// spoken description (requirements 4.10, 4.11, 4.12, 4.13).
@Suite struct TextPlacementTests {
    private static let tolerance = 1e-9

    private func isClose(_ value: Double, _ expected: Double) -> Bool {
        abs(value - expected) < Self.tolerance
    }

    @Test func clampsComponentsOnInit() {
        let placement = TextPlacement(x: -0.4, y: 1.7)
        #expect(placement.x == 0)
        #expect(placement.y == 1)
        let inside = TextPlacement(x: 0.25, y: 0.75)
        #expect(inside.x == 0.25)
        #expect(inside.y == 0.75)
    }

    @Test func clampsComponentsOnDecode() throws {
        let json = Data(#"{"x": 2.5, "y": -3}"#.utf8)
        let placement = try JSONDecoder().decode(TextPlacement.self, from: json)
        #expect(placement == TextPlacement(x: 1, y: 0))
    }

    @Test func survivesAnEncodeDecodeRoundTrip() throws {
        let original = TextPlacement(x: 0.3, y: 0.85)
        let data = try JSONEncoder().encode(original)
        #expect(try JSONDecoder().decode(TextPlacement.self, from: data) == original)
    }

    @Test func centerIsTheMiddleOfTheArea() {
        #expect(TextPlacement.center == TextPlacement(x: 0.5, y: 0.5))
    }

    @Test(arguments: [
        ("topLeading", 0.0, 0.0),
        ("top", 0.5, 0.0),
        ("topTrailing", 1.0, 0.0),
        ("leading", 0.0, 0.5),
        ("center", 0.5, 0.5),
        ("trailing", 1.0, 0.5),
        ("bottomLeading", 0.0, 1.0),
        ("bottom", 0.5, 1.0),
        ("bottomTrailing", 1.0, 1.0),
    ])
    func mapsEachLegacyPositionToItsPoint(rawValue: String, x: Double, y: Double) {
        #expect(TextPlacement(legacyPosition: rawValue) == TextPlacement(x: x, y: y))
    }

    @Test func rejectsAnUnknownLegacyPosition() {
        #expect(TextPlacement(legacyPosition: "middle") == nil)
        #expect(TextPlacement(legacyPosition: "") == nil)
    }

    @Test(arguments: [
        (CGPoint(x: 0, y: 0), 0.0, 0.0),
        (CGPoint(x: 400, y: 0), 1.0, 0.0),
        (CGPoint(x: 0, y: 200), 0.0, 1.0),
        (CGPoint(x: 400, y: 200), 1.0, 1.0),
        (CGPoint(x: 200, y: 100), 0.5, 0.5),
        (CGPoint(x: 100, y: 150), 0.25, 0.75),
    ])
    func mapsAPointInsideTheAreaToAPlacement(point: CGPoint, x: Double, y: Double) {
        let placement = TextPlacement.placement(at: point, in: CGSize(width: 400, height: 200))
        #expect(isClose(placement.x, x))
        #expect(isClose(placement.y, y))
    }

    @Test func clampsAPointOutsideTheAreaToTheEdges() {
        let size = CGSize(width: 400, height: 200)
        #expect(TextPlacement.placement(at: CGPoint(x: -50, y: 500), in: size) == TextPlacement(x: 0, y: 1))
        #expect(TextPlacement.placement(at: CGPoint(x: 900, y: -10), in: size) == TextPlacement(x: 1, y: 0))
    }

    @Test func mapsAnyPointInAnEmptyAreaToTheCenter() {
        #expect(TextPlacement.placement(at: CGPoint(x: 10, y: 10), in: .zero) == .center)
    }

    @Test func keyboardStepIsFivePercent() {
        #expect(TextPlacement.keyboardStep == 0.05)
    }

    @Test func movesOneKeyboardStepInEachDirection() {
        let start = TextPlacement.center
        let up = start.moved(.up)
        #expect(isClose(up.x, 0.5))
        #expect(isClose(up.y, 0.45))
        let down = start.moved(.down)
        #expect(isClose(down.x, 0.5))
        #expect(isClose(down.y, 0.55))
        let left = start.moved(.left)
        #expect(isClose(left.x, 0.45))
        #expect(isClose(left.y, 0.5))
        let right = start.moved(.right)
        #expect(isClose(right.x, 0.55))
        #expect(isClose(right.y, 0.5))
    }

    @Test func stopsAtTheEdgesOfTheArea() {
        let topLeading = TextPlacement(x: 0, y: 0)
        #expect(topLeading.moved(.up) == topLeading)
        #expect(topLeading.moved(.left) == topLeading)
        let bottomTrailing = TextPlacement(x: 1, y: 1)
        #expect(bottomTrailing.moved(.down) == bottomTrailing)
        #expect(bottomTrailing.moved(.right) == bottomTrailing)
        #expect(TextPlacement(x: 0.98, y: 0.02).moved(.right) == TextPlacement(x: 1, y: 0.02))
        #expect(TextPlacement(x: 0.98, y: 0.02).moved(.up) == TextPlacement(x: 0.98, y: 0))
    }

    @Test func repeatedStepsReachTheEdgeAndStayThere() {
        var placement = TextPlacement.center
        for _ in 0..<30 {
            placement = placement.moved(.left)
        }
        #expect(placement.x == 0)
        #expect(isClose(placement.y, 0.5))
    }

    @Test(arguments: [
        (0.0, TextAlignment.leading),
        (0.2, .leading),
        (0.33, .leading),
        (0.34, .center),
        (0.5, .center),
        (0.66, .center),
        (0.67, .trailing),
        (1.0, .trailing),
    ])
    func alignsWrappedLinesByThirds(x: Double, alignment: TextAlignment) {
        #expect(TextPlacement(x: x, y: 0.5).textAlignment == alignment)
    }

    @Test(arguments: [
        (0.0, 0.0, "oben links"),
        (0.5, 0.1, "oben Mitte"),
        (0.9, 0.2, "oben rechts"),
        (0.1, 0.5, "Mitte links"),
        (0.5, 0.5, "Mitte"),
        (1.0, 0.6, "Mitte rechts"),
        (0.2, 0.9, "unten links"),
        (0.4, 1.0, "unten Mitte"),
        (1.0, 1.0, "unten rechts"),
    ])
    func describesTheNearestOfNineRegionsInGerman(x: Double, y: Double, words: String) {
        #expect(TextPlacement(x: x, y: y).spokenDescription == words)
    }
}
