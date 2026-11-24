/// The phrase's font family, size, color and placement (requirements 4.1–4.4, 4.9).
struct TextStyle: Hashable, Sendable {
    /// The allowed font sizes in points (requirement 4.2).
    static let sizeRange: ClosedRange<Double> = 12...200

    /// Bundled Raleway Thin, 96 pt, opaque white, centered (requirement 4.9).
    static let `default` = TextStyle(fontFamily: nil, fontSize: defaultFontSize, color: .white, placement: .center)

    private static let defaultFontSize: Double = 96

    /// The font family name; `nil` for the bundled Raleway Thin, ``FontResolver/systemFontFamily`` for the system font
    /// in light weight.
    var fontFamily: String?

    /// The font size in points, always clamped to ``sizeRange``.
    var fontSize: Double {
        didSet {
            let clamped = Self.clampedSize(fontSize)
            if clamped != fontSize {
                fontSize = clamped
            }
        }
    }

    /// The text color including opacity.
    var color: RGBAColor

    /// Where the phrase sits inside the allowed area of every display.
    var placement: TextPlacement

    /// Creates a style, clamping the font size to ``sizeRange``.
    init(fontFamily: String?, fontSize: Double, color: RGBAColor, placement: TextPlacement) {
        self.fontFamily = fontFamily
        self.fontSize = Self.clampedSize(fontSize)
        self.color = color
        self.placement = placement
    }

    private static func clampedSize(_ size: Double) -> Double {
        guard !size.isNaN else { return defaultFontSize }
        return min(max(size, sizeRange.lowerBound), sizeRange.upperBound)
    }
}
