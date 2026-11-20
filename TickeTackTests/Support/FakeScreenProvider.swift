import CoreGraphics

@testable import TickeTack

/// A `ScreenProviding` test double whose connected screens the test sets directly.
@MainActor
final class FakeScreenProvider: ScreenProviding {
    /// The screens returned by `screens()`; change it to simulate connecting or disconnecting displays.
    var connectedScreens: [ScreenDescriptor]

    /// Creates a provider that reports `screens` as connected.
    init(screens: [ScreenDescriptor] = []) {
        connectedScreens = screens
    }

    /// Returns the screens the test configured.
    func screens() -> [ScreenDescriptor] {
        connectedScreens
    }
}

extension ScreenDescriptor {
    /// Builds a descriptor for tests with a frame derived from the display ID so screens never overlap.
    static func fake(id: CGDirectDisplayID, name: String = "Display", isMain: Bool = false) -> ScreenDescriptor {
        let frame = CGRect(x: CGFloat(id) * 2_000, y: 0, width: 1_512, height: 982)
        return ScreenDescriptor(
            displayID: id,
            name: name,
            frame: frame,
            visibleFrame: frame.insetBy(dx: 0, dy: 24),
            isMain: isMain
        )
    }
}
