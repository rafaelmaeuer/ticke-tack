import AppKit
import SwiftUI

/// Turns a stored font family into the font the phrase is drawn in (requirements 4.1, 4.8, 4.9).
@MainActor
struct FontResolver {
    private static let regularWeight = 5

    private let fontManager: NSFontManager

    /// Creates a resolver that reads the installed fonts from `fontManager`.
    init(fontManager: NSFontManager = .shared) {
        self.fontManager = fontManager
    }

    /// The installed font families for the picker, sorted and without duplicates or hidden system families.
    func availableFamilies() -> [String] {
        Set(fontManager.availableFontFamilies)
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// Whether a font family with exactly this name is installed.
    func isInstalled(_ family: String) -> Bool {
        fontManager.availableFontFamilies.contains(family)
    }

    /// Resolves `family` at `size` points.
    ///
    /// A `nil` or uninstalled family yields the system font in light weight; otherwise the family at regular weight.
    func font(family: String?, size: Double) -> Font {
        guard let family, isInstalled(family),
            let nsFont = fontManager.font(
                withFamily: family,
                traits: [],
                weight: Self.regularWeight,
                size: CGFloat(size)
            )
        else {
            return .system(size: size, weight: .light)
        }
        return Font(nsFont as CTFont)
    }
}
