import CoreGraphics
import Testing

@testable import TickeTack

/// Verifies the diff between existing overlay windows and target screens (requirement 3.5).
@Suite struct OverlayPlanTests {
    private let first = ScreenDescriptor.fake(id: 1, isMain: true)
    private let second = ScreenDescriptor.fake(id: 2)
    private let third = ScreenDescriptor.fake(id: 3)

    @Test func createsWindowsForNewDisplays() {
        let plan = OverlayPlan.make(existing: [], targets: [first, second])
        #expect(plan == OverlayPlan(create: [first, second], update: [], remove: []))
    }

    @Test func removesWindowsOfVanishedDisplays() {
        let plan = OverlayPlan.make(existing: [1, 2, 3], targets: [first])
        #expect(plan == OverlayPlan(create: [], update: [first], remove: [2, 3]))
    }

    @Test func createsUpdatesAndRemovesTogether() {
        let plan = OverlayPlan.make(existing: [1, 2], targets: [second, third])
        #expect(plan == OverlayPlan(create: [third], update: [second], remove: [1]))
    }

    @Test func identicalSetsOnlyUpdate() {
        let plan = OverlayPlan.make(existing: [1, 2], targets: [first, second])
        #expect(plan == OverlayPlan(create: [], update: [first, second], remove: []))
    }

    @Test func emptyInputYieldsAnEmptyPlan() {
        let plan = OverlayPlan.make(existing: [], targets: [])
        #expect(plan == OverlayPlan(create: [], update: [], remove: []))
        #expect(plan.isEmpty)
    }

    @Test func noTargetsRemovesEveryWindow() {
        let plan = OverlayPlan.make(existing: [1, 2], targets: [])
        #expect(plan == OverlayPlan(create: [], update: [], remove: [1, 2]))
    }
}
