import CoreGraphics
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the phrase area stays inside the visible frame with the 48 pt margin (requirements 4.5, 4.6).
@Suite struct OverlayLayoutTests {
    private func screen(frame: CGRect, visibleFrame: CGRect) -> ScreenDescriptor {
        ScreenDescriptor(displayID: 1, name: "Display", frame: frame, visibleFrame: visibleFrame, isMain: true)
    }

    @Test func topMenuBarAndBottomDockAddTheirHeightsToTheMargin() {
        let frame = CGRect(x: 0, y: 0, width: 1_512, height: 982)
        let visibleFrame = CGRect(x: 0, y: 70, width: 1_512, height: 888)
        let layout = OverlayLayout(screen: screen(frame: frame, visibleFrame: visibleFrame))
        #expect(layout.insets == EdgeInsets(top: 72, leading: 48, bottom: 118, trailing: 48))
        #expect(layout.maxTextWidth == 1_416)
    }

    @Test func aLeftSideDockAddsItsWidthToTheLeadingInset() {
        let frame = CGRect(x: 0, y: 0, width: 1_512, height: 982)
        let visibleFrame = CGRect(x: 80, y: 0, width: 1_432, height: 958)
        let layout = OverlayLayout(screen: screen(frame: frame, visibleFrame: visibleFrame))
        #expect(layout.insets == EdgeInsets(top: 72, leading: 128, bottom: 48, trailing: 48))
        #expect(layout.maxTextWidth == 1_336)
    }

    @Test func aRightSideDockOnAnOffsetScreenAddsItsWidthToTheTrailingInset() {
        let frame = CGRect(x: -1_920, y: 300, width: 1_920, height: 1_080)
        let visibleFrame = CGRect(x: -1_920, y: 300, width: 1_840, height: 1_080)
        let layout = OverlayLayout(screen: screen(frame: frame, visibleFrame: visibleFrame))
        #expect(layout.insets == EdgeInsets(top: 48, leading: 48, bottom: 48, trailing: 128))
        #expect(layout.maxTextWidth == 1_744)
    }

    @Test func theMaximumTextWidthIsNeverNegative() {
        let frame = CGRect(x: 0, y: 0, width: 60, height: 60)
        let layout = OverlayLayout(screen: screen(frame: frame, visibleFrame: frame))
        #expect(layout.maxTextWidth == 0)
    }
}
