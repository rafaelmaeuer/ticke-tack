import CoreGraphics
import SwiftUI

/// Where the phrase sits inside the allowed area: (0, 0) is top-leading, (1, 1) is bottom-trailing
/// (requirements 4.10–4.13).
///
/// The phrase's own point (x, y) is aligned with the area's point (x, y), so every value in 0…1 keeps the whole
/// phrase inside the area, and the nine old positions map exactly to x, y ∈ {0, 0.5, 1}. Storing a unit point
/// keeps the phrase at the same relative place on every display and after a resolution change.
struct TextPlacement: Codable, Hashable, Sendable {
    /// A direction for a keyboard step.
    enum MoveDirection: Sendable {
        case up, down, left, right
    }

    private enum CodingKeys: String, CodingKey {
        case x, y
    }

    /// Horizontal position in 0…1, from leading to trailing.
    var x: Double

    /// Vertical position in 0…1, from top to bottom.
    var y: Double

    /// The middle of the allowed area, the default placement (requirement 4.9).
    static let center = TextPlacement(x: 0.5, y: 0.5)

    /// The distance one arrow key press moves the placement (requirement 4.12).
    static let keyboardStep: Double = 0.05

    /// Creates a placement, clamping both components to 0…1.
    init(x: Double, y: Double) {
        self.x = Self.clamped(x)
        self.y = Self.clamped(y)
    }

    /// Creates the placement of one of the nine positions stored by earlier versions (requirement 4.13).
    ///
    /// Returns `nil` for any raw value that was never a position.
    init?(legacyPosition rawValue: String) {
        switch rawValue {
        case "topLeading": self.init(x: 0, y: 0)
        case "top": self.init(x: 0.5, y: 0)
        case "topTrailing": self.init(x: 1, y: 0)
        case "leading": self.init(x: 0, y: 0.5)
        case "center": self.init(x: 0.5, y: 0.5)
        case "trailing": self.init(x: 1, y: 0.5)
        case "bottomLeading": self.init(x: 0, y: 1)
        case "bottom": self.init(x: 0.5, y: 1)
        case "bottomTrailing": self.init(x: 1, y: 1)
        default: return nil
        }
    }

    /// Decodes a placement, clamping both components to 0…1 so a hand-edited value cannot push the phrase out.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            x: try container.decode(Double.self, forKey: .x),
            y: try container.decode(Double.self, forKey: .y)
        )
    }

    /// Maps a point inside a rectangle of `size` (preview coordinates) to a placement, clamped to 0…1
    /// (requirement 4.10). An empty axis maps to the middle.
    static func placement(at point: CGPoint, in size: CGSize) -> TextPlacement {
        let x = size.width > 0 ? Double(point.x / size.width) : 0.5
        let y = size.height > 0 ? Double(point.y / size.height) : 0.5
        return TextPlacement(x: x, y: y)
    }

    /// The placement one keyboard step away in `direction`; it stops at the edges of the area (requirement 4.12).
    func moved(_ direction: MoveDirection) -> TextPlacement {
        switch direction {
        case .up: return TextPlacement(x: x, y: y - Self.keyboardStep)
        case .down: return TextPlacement(x: x, y: y + Self.keyboardStep)
        case .left: return TextPlacement(x: x - Self.keyboardStep, y: y)
        case .right: return TextPlacement(x: x + Self.keyboardStep, y: y)
        }
    }

    /// The alignment of wrapped lines: leading in the left third, trailing in the right third, else centered.
    var textAlignment: TextAlignment {
        switch Self.third(of: x) {
        case .low: return .leading
        case .middle: return .center
        case .high: return .trailing
        }
    }

    /// The German words for the nearest of nine regions, for example "oben links" or "Mitte" (requirement 4.12).
    var spokenDescription: String {
        switch (Self.third(of: y), Self.third(of: x)) {
        case (.low, .low): return String(localized: "oben links")
        case (.low, .middle): return String(localized: "oben Mitte")
        case (.low, .high): return String(localized: "oben rechts")
        case (.middle, .low): return String(localized: "Mitte links")
        case (.middle, .middle): return String(localized: "Mitte")
        case (.middle, .high): return String(localized: "Mitte rechts")
        case (.high, .low): return String(localized: "unten links")
        case (.high, .middle): return String(localized: "unten Mitte")
        case (.high, .high): return String(localized: "unten rechts")
        }
    }

    private enum Third {
        case low, middle, high
    }

    private static func third(of value: Double) -> Third {
        if value < 1.0 / 3.0 { return .low }
        if value > 2.0 / 3.0 { return .high }
        return .middle
    }

    private static func clamped(_ value: Double) -> Double {
        guard !value.isNaN else { return 0.5 }
        return min(max(value, 0), 1)
    }
}
