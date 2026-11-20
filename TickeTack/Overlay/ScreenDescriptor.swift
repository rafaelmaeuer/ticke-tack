import CoreGraphics

/// A snapshot of one connected display, independent of `NSScreen` (requirement 3.7).
struct ScreenDescriptor: Hashable, Sendable {
    /// The stable display identity used to key overlay windows and the stored selection.
    let displayID: CGDirectDisplayID
    /// The display name as macOS shows it.
    let name: String
    /// The full display frame in global AppKit coordinates.
    let frame: CGRect
    /// The frame without the menu bar and Dock areas.
    let visibleFrame: CGRect
    /// Whether this is the main display (the menu bar screen).
    let isMain: Bool
}
