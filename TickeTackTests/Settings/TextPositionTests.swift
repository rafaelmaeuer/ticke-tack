import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the nine text positions and their frame and text alignments (requirement 4.4).
@Suite struct TextPositionTests {
    @Test func offersExactlyNinePositions() {
        #expect(TextPosition.allCases.count == 9)
    }

    @Test func everyPositionMapsToADistinctFrameAlignment() {
        let alignments = TextPosition.allCases.map(\.alignment)
        for (index, alignment) in alignments.enumerated() {
            for other in alignments[(index + 1)...] {
                #expect(alignment != other)
            }
        }
    }

    @Test(arguments: [
        (TextPosition.topLeading, Alignment.topLeading, TextAlignment.leading),
        (.top, .top, .center),
        (.topTrailing, .topTrailing, .trailing),
        (.leading, .leading, .leading),
        (.center, .center, .center),
        (.trailing, .trailing, .trailing),
        (.bottomLeading, .bottomLeading, .leading),
        (.bottom, .bottom, .center),
        (.bottomTrailing, .bottomTrailing, .trailing),
    ])
    func mapsToMatchingAlignments(position: TextPosition, alignment: Alignment, textAlignment: TextAlignment) {
        #expect(position.alignment == alignment)
        #expect(position.textAlignment == textAlignment)
    }

    @Test func survivesARawValueRoundTrip() {
        for position in TextPosition.allCases {
            #expect(TextPosition(rawValue: position.rawValue) == position)
        }
        #expect(TextPosition(rawValue: "middle") == nil)
    }
}
