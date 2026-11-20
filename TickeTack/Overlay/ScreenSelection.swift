/// Decides which connected screens show the phrase (requirements 1.1, 3.2–3.4).
enum ScreenSelection {
    /// Returns every screen for `.allDisplays`; for `.display(id:name:)` the screen with that ID, or the main screen
    /// (the first screen when none is marked main) while it is disconnected; no screens yields none.
    ///
    /// The fallback never changes the selection itself, so the selected display is used again once it reconnects.
    static func targets(for selection: MonitorSelection, in screens: [ScreenDescriptor]) -> [ScreenDescriptor] {
        switch selection {
        case .allDisplays:
            return screens
        case .display(let id, _):
            if let selected = screens.first(where: { $0.displayID == id }) {
                return [selected]
            }
            guard let fallback = screens.first(where: \.isMain) ?? screens.first else {
                return []
            }
            return [fallback]
        }
    }
}
