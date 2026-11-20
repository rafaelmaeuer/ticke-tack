import AppKit

/// Reads the connected displays from `NSScreen.screens` (requirements 3.1, 3.7).
@MainActor
struct SystemScreenProvider: ScreenProviding {
    private static let screenNumberKey = NSDeviceDescriptionKey("NSScreenNumber")

    /// Creates a provider over the system's screen list.
    init() {}

    /// Returns one descriptor per screen that has a display number, keyed by its `CGDirectDisplayID`.
    ///
    /// The main display is the menu bar screen (`CGMainDisplayID()`, the first entry of `NSScreen.screens`),
    /// not `NSScreen.main`, which follows the key window.
    func screens() -> [ScreenDescriptor] {
        let mainDisplayID = CGMainDisplayID()
        return NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[Self.screenNumberKey] as? NSNumber else {
                return nil
            }
            let displayID = CGDirectDisplayID(number.uint32Value)
            return ScreenDescriptor(
                displayID: displayID,
                name: screen.localizedName,
                frame: screen.frame,
                visibleFrame: screen.visibleFrame,
                isMain: displayID == mainDisplayID
            )
        }
    }
}
