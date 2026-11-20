import CoreGraphics

/// The displays that show the phrase (requirements 3.1–3.4, 3.7).
///
/// A single display is identified by its stable `CGDirectDisplayID`; the name is the last known display name,
/// used for labels while the display is disconnected. The JSON form is `{"allDisplays":{}}` or
/// `{"display":{"id":4280324,"name":"LG UltraFine"}}`.
enum MonitorSelection: Codable, Hashable, Sendable {
    /// Show the phrase on every connected display.
    case allDisplays
    /// Show the phrase on one display only.
    case display(id: CGDirectDisplayID, name: String)
}
