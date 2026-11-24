import AppKit
import CoreText
import OSLog
import SwiftUI

/// Turns a stored font family into the font the phrase is drawn in (requirements 4.1, 4.8, 4.9, 4.14).
@MainActor
struct FontResolver {
    /// Stored value for the system font; "."-prefixed names are hidden system families, so it never clashes.
    nonisolated static let systemFontFamily = ".SystemFont"
    /// PostScript name of the bundled default font in `Resources/Fonts/Raleway-Thin.ttf`.
    nonisolated static let bundledFontName = "Raleway-Thin"

    private static let bundledFontFamily = "Raleway"
    private static let regularWeight = 5
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TickeTack",
        category: "FontResolver"
    )

    // Registration is process-wide, so the outcome per font URL is remembered to register and log only once.
    private static var registrationOutcomes: [URL: Bool] = [:]
    private static var hasLoggedMissingFont = false

    private let fontManager: NSFontManager
    /// Whether the bundled default font is registered for this process and can be used.
    let isBundledFontRegistered: Bool

    /// Creates a resolver that reads the installed fonts from `fontManager` and the default font from `bundle`.
    ///
    /// The first resolver per process registers the bundled font; a failure is logged once and leaves the
    /// system font as the fallback (4.8).
    init(fontManager: NSFontManager = .shared, bundle: Bundle = .main) {
        self.fontManager = fontManager
        self.isBundledFontRegistered = Self.registerBundledFont(in: bundle)
    }

    /// The URL of the bundled default font in `bundle`, if the bundle contains it.
    ///
    /// Xcode's synchronized folders may copy `Resources/Fonts` flat into the bundle, so both places are checked.
    nonisolated static func bundledFontURL(in bundle: Bundle) -> URL? {
        bundle.url(forResource: bundledFontName, withExtension: "ttf", subdirectory: "Fonts")
            ?? bundle.url(forResource: bundledFontName, withExtension: "ttf")
    }

    /// The installed font families for the picker, sorted and without duplicates or hidden system families.
    ///
    /// The bundled "Raleway" family is left out while its only member is the bundled Thin face, because the
    /// picker offers it as the default entry; a system-wide Raleway installation with more faces stays listed.
    func availableFamilies() -> [String] {
        Set(fontManager.availableFontFamilies)
            .filter { !$0.hasPrefix(".") && !isOnlyBundledFamily($0) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// Whether a font family with exactly this name is installed.
    func isInstalled(_ family: String) -> Bool {
        fontManager.availableFontFamilies.contains(family)
    }

    /// The AppKit font for `family` at `size` points, or `nil` when the light system font fallback applies.
    ///
    /// `nil` means the bundled default font, `systemFontFamily` and any unresolvable family mean the fallback,
    /// and an installed family resolves at regular weight.
    func nsFont(family: String?, size: Double) -> NSFont? {
        guard let family else {
            return isBundledFontRegistered ? NSFont(name: Self.bundledFontName, size: CGFloat(size)) : nil
        }
        guard family != Self.systemFontFamily, isInstalled(family) else {
            return nil
        }
        return fontManager.font(withFamily: family, traits: [], weight: Self.regularWeight, size: CGFloat(size))
    }

    /// Resolves `family` at `size` points.
    ///
    /// `nil` yields the bundled Raleway Thin; `systemFontFamily` and anything that cannot be resolved yield the
    /// system font in light weight (4.8); an installed family resolves at regular weight.
    func font(family: String?, size: Double) -> Font {
        guard let nsFont = nsFont(family: family, size: size) else {
            return .system(size: size, weight: .light)
        }
        return Font(nsFont as CTFont)
    }

    private func isOnlyBundledFamily(_ family: String) -> Bool {
        guard family == Self.bundledFontFamily, let members = fontManager.availableMembers(ofFontFamily: family) else {
            return false
        }
        return members.allSatisfy { ($0.first as? String) == Self.bundledFontName }
    }

    private static func registerBundledFont(in bundle: Bundle) -> Bool {
        guard let url = bundledFontURL(in: bundle) else {
            if !hasLoggedMissingFont {
                hasLoggedMissingFont = true
                logger.error("Bundled font \(bundledFontName, privacy: .public) is missing; using the system font")
            }
            return false
        }
        if let outcome = registrationOutcomes[url] {
            return outcome
        }
        var error: Unmanaged<CFError>?
        var isRegistered = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        if !isRegistered, let registrationError = error?.takeRetainedValue() {
            // Another copy of the code (e.g. a test host) may already have registered the same file.
            if CFErrorGetCode(registrationError) == CTFontManagerError.alreadyRegistered.rawValue {
                isRegistered = true
            } else {
                logger.error(
                    "Registering \(bundledFontName, privacy: .public) failed: \(registrationError.localizedDescription)"
                )
            }
        }
        registrationOutcomes[url] = isRegistered
        return isRegistered
    }
}
