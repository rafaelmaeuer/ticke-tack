import CoreGraphics
import Testing

@testable import TickeTack

/// Verifies where the shared placement layout puts its subview inside the allowed area (requirements 4.5, 4.11).
@Suite struct PlacementLayoutTests {
    private let bounds = CGRect(x: 48, y: 72, width: 1_000, height: 600)
    private let size = CGSize(width: 200, height: 100)

    @Test func placesTheSubviewAtTheTopLeadingCornerForZeroZero() {
        let origin = PlacementLayout.origin(for: size, in: bounds, placement: TextPlacement(x: 0, y: 0))
        #expect(origin == CGPoint(x: 48, y: 72))
    }

    @Test func centersTheSubviewForTheCenterPlacement() {
        let origin = PlacementLayout.origin(for: size, in: bounds, placement: .center)
        #expect(origin == CGPoint(x: 48 + 400, y: 72 + 250))
    }

    @Test func placesTheSubviewAtTheBottomTrailingCornerForOneOne() {
        let origin = PlacementLayout.origin(for: size, in: bounds, placement: TextPlacement(x: 1, y: 1))
        #expect(origin == CGPoint(x: 48 + 800, y: 72 + 500))
    }

    @Test func keepsTheSubviewInsideTheBoundsForEveryCornerPlacement() {
        for x in [0.0, 0.5, 1.0] {
            for y in [0.0, 0.5, 1.0] {
                let origin = PlacementLayout.origin(for: size, in: bounds, placement: TextPlacement(x: x, y: y))
                let frame = CGRect(origin: origin, size: size)
                #expect(bounds.contains(frame))
            }
        }
    }

    @Test func pinsAnOversizedSubviewToTheBoundsOriginOnThatAxis() {
        let wide = CGSize(width: 1_200, height: 100)
        let origin = PlacementLayout.origin(for: wide, in: bounds, placement: TextPlacement(x: 1, y: 1))
        #expect(origin == CGPoint(x: 48, y: 72 + 500))

        let tall = CGSize(width: 200, height: 900)
        let tallOrigin = PlacementLayout.origin(for: tall, in: bounds, placement: .center)
        #expect(tallOrigin == CGPoint(x: 48 + 400, y: 72))
    }
}
