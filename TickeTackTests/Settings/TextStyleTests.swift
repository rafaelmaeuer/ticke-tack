import CoreGraphics
import Testing

@testable import TickeTack

/// Verifies the default text style and the font size range (requirements 4.2, 4.9), and that every shared value
/// type is concurrency-safe.
@Suite struct TextStyleTests {
    @Test func defaultStyleIsBundledRalewayThin96PointOpaqueWhiteCentered() {
        let style = TextStyle.default
        // nil is the bundled Raleway Thin; the system font has its own stored value.
        #expect(style.fontFamily == nil)
        #expect(style.fontFamily != FontResolver.systemFontFamily)
        #expect(style.fontSize == 96)
        #expect(style.color == .white)
        #expect(style.color.opacity == 1)
        #expect(style.placement == .center)
    }

    @Test func sizeRangeIsTwelveToTwoHundredPoints() {
        #expect(TextStyle.sizeRange == 12...200)
    }

    @Test(arguments: [(3.0, 12.0), (12.0, 12.0), (64.0, 64.0), (200.0, 200.0), (500.0, 200.0)])
    func clampsTheFontSizeOnInit(requested: Double, expected: Double) {
        let topTrailing = TextPlacement(x: 1, y: 0)
        let style = TextStyle(fontFamily: "Avenir", fontSize: requested, color: .white, placement: topTrailing)
        #expect(style.fontSize == expected)
        #expect(style.fontFamily == "Avenir")
        #expect(style.placement == topTrailing)
    }

    @Test func clampsTheFontSizeOnMutation() {
        var style = TextStyle.default
        style.fontSize = 500
        #expect(style.fontSize == 200)
        style.fontSize = 3
        #expect(style.fontSize == 12)
    }

    @Test func allSharedValueTypesAreSendableValues() {
        requireSendableValue(TextPlacement.self)
        requireSendableValue(RGBAColor.self)
        requireSendableValue(MonitorSelection.self)
        requireSendableValue(TextStyle.self)
        requireSendableValue(ScreenDescriptor.self)
        requireSendableValue(LoginItemStatus.self)
    }

    @Test func screenDescriptorKeepsItsValues() {
        let frame = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let visible = CGRect(x: 0, y: 70, width: 1920, height: 985)
        let screen = ScreenDescriptor(displayID: 7, name: "Built-in", frame: frame, visibleFrame: visible, isMain: true)
        #expect(screen.displayID == 7)
        #expect(screen.name == "Built-in")
        #expect(screen.frame == frame)
        #expect(screen.visibleFrame == visible)
        #expect(screen.isMain)
        let same = ScreenDescriptor(displayID: 7, name: "Built-in", frame: frame, visibleFrame: visible, isMain: true)
        #expect(screen == same)
    }

    @Test func loginItemStatusHasFourDistinctStates() {
        let states: [LoginItemStatus] = [.enabled, .notRegistered, .requiresApproval, .notFound]
        for (index, state) in states.enumerated() {
            for other in states[(index + 1)...] {
                #expect(state != other)
            }
        }
    }

    private func requireSendableValue<Value: Sendable & Equatable>(_: Value.Type) {}
}
