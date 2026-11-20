import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the 3×3 position grid, its German accessibility labels and arrow-key movement
/// (requirements 4.4, 8.7).
@MainActor @Suite struct PositionPickerTests {
    @Test func theGridHoldsEveryPositionOnceInReadingOrder() {
        let rows = PositionPicker.rows
        #expect(rows.count == 3)
        #expect(rows.allSatisfy { $0.count == 3 })
        #expect(rows.flatMap { $0 } == TextPosition.allCases)
    }

    @Test func everyPositionHasADistinctGermanLabel() {
        #expect(PositionPicker.label(for: .topLeading) == "oben links")
        #expect(PositionPicker.label(for: .top) == "oben Mitte")
        #expect(PositionPicker.label(for: .center) == "Mitte")
        #expect(PositionPicker.label(for: .trailing) == "Mitte rechts")
        #expect(PositionPicker.label(for: .bottomTrailing) == "unten rechts")
        let labels = TextPosition.allCases.map { PositionPicker.label(for: $0) }
        #expect(Set(labels).count == TextPosition.allCases.count)
        #expect(labels.allSatisfy { !$0.isEmpty })
    }

    @Test(arguments: [
        (TextPosition.center, PositionPicker.MoveDirection.up, TextPosition.top),
        (.center, .down, .bottom),
        (.center, .left, .leading),
        (.center, .right, .trailing),
        (.top, .left, .topLeading),
        (.leading, .right, .center),
        (.bottomLeading, .up, .leading),
    ])
    func arrowKeysMoveTheSelectionToTheNeighbour(
        start: TextPosition,
        direction: PositionPicker.MoveDirection,
        expected: TextPosition
    ) {
        #expect(PositionPicker.position(from: start, moving: direction) == expected)
    }

    @Test(arguments: [
        (TextPosition.topLeading, PositionPicker.MoveDirection.up),
        (.topLeading, .left),
        (.bottomTrailing, .down),
        (.bottomTrailing, .right),
    ])
    func arrowKeysStopAtTheGridEdge(start: TextPosition, direction: PositionPicker.MoveDirection) {
        #expect(PositionPicker.position(from: start, moving: direction) == start)
    }

    @Test func theHostedPickerLaysOut() {
        let hostingView = NSHostingView(rootView: PositionPicker("Position", selection: .constant(.center)))
        hostingView.frame = CGRect(x: 0, y: 0, width: 300, height: 200)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }
}
