import CoreGraphics

/// The window changes that bring the existing overlays in line with the target screens (requirement 3.5).
struct OverlayPlan: Equatable, Sendable {
    /// Target screens without an overlay window yet, in target order.
    let create: [ScreenDescriptor]
    /// Target screens that already have a window, which is moved and resized to the current geometry.
    let update: [ScreenDescriptor]
    /// Display IDs whose windows are no longer targeted.
    let remove: Set<CGDirectDisplayID>

    /// Whether the plan changes nothing.
    var isEmpty: Bool { create.isEmpty && update.isEmpty && remove.isEmpty }

    /// Diffs the display IDs of the existing windows against the target screens.
    static func make(existing: Set<CGDirectDisplayID>, targets: [ScreenDescriptor]) -> OverlayPlan {
        let targetIDs = Set(targets.map(\.displayID))
        return OverlayPlan(
            create: targets.filter { !existing.contains($0.displayID) },
            update: targets.filter { existing.contains($0.displayID) },
            remove: existing.subtracting(targetIDs)
        )
    }
}
