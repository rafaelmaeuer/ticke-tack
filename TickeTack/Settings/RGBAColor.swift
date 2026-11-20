import AppKit
import SwiftUI

/// An sRGB color with opacity, stored as components in `0...1` (requirement 4.3).
///
/// Components are clamped when the color is created or decoded; non-numbers become 0. The JSON form is
/// `{"red":1,"green":1,"blue":1,"opacity":1}`.
struct RGBAColor: Codable, Hashable, Sendable {
    /// Red component in `0...1`.
    var red: Double
    /// Green component in `0...1`.
    var green: Double
    /// Blue component in `0...1`.
    var blue: Double
    /// Opacity in `0...1`.
    var opacity: Double

    /// Opaque white, the default phrase color.
    static let white = RGBAColor(red: 1, green: 1, blue: 1, opacity: 1)

    private enum CodingKeys: String, CodingKey {
        case red, green, blue, opacity
    }

    /// Creates a color, clamping each component to `0...1`.
    init(red: Double, green: Double, blue: Double, opacity: Double) {
        self.red = Self.clamped(red)
        self.green = Self.clamped(green)
        self.blue = Self.clamped(blue)
        self.opacity = Self.clamped(opacity)
    }

    /// Creates a color from a SwiftUI color converted to sRGB; falls back to white if it cannot be converted.
    init(_ color: Color) {
        guard let srgb = NSColor(color).usingColorSpace(.sRGB) else {
            self = .white
            return
        }
        self.init(
            red: Double(srgb.redComponent),
            green: Double(srgb.greenComponent),
            blue: Double(srgb.blueComponent),
            opacity: Double(srgb.alphaComponent)
        )
    }

    /// Decodes a color and clamps its components to `0...1`.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            red: try container.decode(Double.self, forKey: .red),
            green: try container.decode(Double.self, forKey: .green),
            blue: try container.decode(Double.self, forKey: .blue),
            opacity: try container.decode(Double.self, forKey: .opacity)
        )
    }

    /// The SwiftUI color in the sRGB color space.
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    private static func clamped(_ value: Double) -> Double {
        guard !value.isNaN else { return 0 }
        return min(max(value, 0), 1)
    }
}
