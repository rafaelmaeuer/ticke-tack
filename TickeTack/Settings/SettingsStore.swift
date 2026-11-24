import Foundation
import Observation
import TimePhraseEngine
import os

/// The persisted user preferences: variant, text style, monitor selection and menu bar item visibility
/// (requirements 1.10, 3.4, 4.2, 4.7, 4.9, 4.13, 5.3, 5.4, 6.7, 8.4–8.6).
///
/// Every key is loaded and validated on its own when the store is created; an invalid value is replaced by its
/// default and rewritten while the other keys keep their values. Setters write through to the injected defaults
/// immediately. The variant setter accepts any identifier; a variant that becomes unknown while the app runs is
/// reset by the phrase provider through ``resetVariant()``. A position stored by an earlier version is migrated
/// once to its placement.
@MainActor @Observable
final class SettingsStore {
    /// Standard German, used when no valid variant is stored (requirement 5.4).
    static let defaultVariant: VariantID = .de2

    /// The selected phrase variant, stored as its raw string.
    var variant: VariantID {
        didSet { writeVariant() }
    }

    /// The phrase's font family, size, color and placement; each field is stored under its own key.
    ///
    /// An absent `fontFamily` key means the bundled Raleway Thin; ``FontResolver/systemFontFamily`` is stored and
    /// restored like any other family name (requirements 4.1, 4.9).
    var textStyle: TextStyle {
        didSet { writeTextStyle() }
    }

    /// The displays that show the phrase; a single absent display is kept as stored (requirement 3.4).
    var monitorSelection: MonitorSelection {
        didSet { writeMonitorSelection() }
    }

    /// Whether the menu bar item is inserted; on by default (requirements 6.7, 6.11).
    ///
    /// The menu bar item's insertion binding writes `false` here when the user Command-drags it out of the menu bar.
    var isMenuBarItemShown: Bool {
        didSet { defaults.set(isMenuBarItemShown, forKey: Key.showsMenuBarItem) }
    }

    private enum Key {
        static let variant = "variant"
        static let fontFamily = "fontFamily"
        static let fontSize = "fontSize"
        static let textColor = "textColor"
        static let textPlacement = "textPlacement"
        /// The nine-position key of earlier versions, read once for migration and then removed.
        static let legacyPosition = "textPosition"
        static let monitorSelection = "monitorSelection"
        static let showsMenuBarItem = "showsMenuBarItem"
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TickeTack",
        category: "SettingsStore"
    )

    /// Creates a store over `defaults`, loading and validating every stored setting.
    ///
    /// - Parameter defaults: The defaults domain to read from and write to; tests inject an isolated suite.
    init(defaults: UserDefaults) {
        self.defaults = defaults
        variant = Self.loadVariant(from: defaults)
        textStyle = Self.loadTextStyle(from: defaults)
        monitorSelection = Self.loadMonitorSelection(from: defaults)
        isMenuBarItemShown = Self.loadMenuBarItemShown(from: defaults)
    }

    /// Replaces the variant with ``defaultVariant`` and stores it (requirement 1.10).
    func resetVariant() {
        variant = Self.defaultVariant
    }

    // MARK: Writing

    private func writeVariant() {
        defaults.set(variant.rawValue, forKey: Key.variant)
    }

    private func writeTextStyle() {
        Self.writeFontFamily(textStyle.fontFamily, to: defaults)
        defaults.set(textStyle.fontSize, forKey: Key.fontSize)
        writeJSON(textStyle.color, forKey: Key.textColor)
        writeJSON(textStyle.placement, forKey: Key.textPlacement)
    }

    private func writeMonitorSelection() {
        writeJSON(monitorSelection, forKey: Key.monitorSelection)
    }

    private func writeJSON(_ value: some Encodable, forKey key: String) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            logger.error("Could not encode setting \(key, privacy: .public): \(error.localizedDescription)")
        }
    }

    private static func writeFontFamily(_ family: String?, to defaults: UserDefaults) {
        if let family, !family.isEmpty {
            defaults.set(family, forKey: Key.fontFamily)
        } else {
            defaults.removeObject(forKey: Key.fontFamily)
        }
    }

    // MARK: Loading

    private static func loadVariant(from defaults: UserDefaults) -> VariantID {
        guard let rawValue = defaults.object(forKey: Key.variant) else {
            return defaultVariant
        }
        if let rawValue = rawValue as? String, VariantCatalog.info(for: VariantID(rawValue: rawValue)) != nil {
            return VariantID(rawValue: rawValue)
        }
        defaults.set(defaultVariant.rawValue, forKey: Key.variant)
        return defaultVariant
    }

    private static func loadTextStyle(from defaults: UserDefaults) -> TextStyle {
        let fallback = TextStyle.default
        return TextStyle(
            fontFamily: loadFontFamily(from: defaults),
            fontSize: loadFontSize(from: defaults, fallback: fallback.fontSize),
            color: loadJSON(forKey: Key.textColor, from: defaults, fallback: fallback.color),
            placement: loadPlacement(from: defaults, fallback: fallback.placement)
        )
    }

    private static func loadFontFamily(from defaults: UserDefaults) -> String? {
        guard let stored = defaults.object(forKey: Key.fontFamily) else {
            return nil
        }
        if let family = stored as? String, !family.isEmpty {
            return family
        }
        defaults.removeObject(forKey: Key.fontFamily)
        return nil
    }

    private static func loadFontSize(from defaults: UserDefaults, fallback: Double) -> Double {
        guard let stored = defaults.object(forKey: Key.fontSize) else {
            return fallback
        }
        guard let number = stored as? NSNumber, !number.doubleValue.isNaN else {
            defaults.set(fallback, forKey: Key.fontSize)
            return fallback
        }
        let size = min(max(number.doubleValue, TextStyle.sizeRange.lowerBound), TextStyle.sizeRange.upperBound)
        if size != number.doubleValue {
            defaults.set(size, forKey: Key.fontSize)
        }
        return size
    }

    /// Loads the placement; without one, migrates a known old position. The old key is always removed
    /// (requirement 4.13).
    private static func loadPlacement(from defaults: UserDefaults, fallback: TextPlacement) -> TextPlacement {
        let legacyValue = defaults.object(forKey: Key.legacyPosition)
        defaults.removeObject(forKey: Key.legacyPosition)
        if defaults.object(forKey: Key.textPlacement) == nil,
            let rawValue = legacyValue as? String,
            let migrated = TextPlacement(legacyPosition: rawValue)
        {
            if let data = try? JSONEncoder().encode(migrated) {
                defaults.set(data, forKey: Key.textPlacement)
            }
            return migrated
        }
        return loadJSON(forKey: Key.textPlacement, from: defaults, fallback: fallback)
    }

    private static func loadMonitorSelection(from defaults: UserDefaults) -> MonitorSelection {
        loadJSON(forKey: Key.monitorSelection, from: defaults, fallback: MonitorSelection.allDisplays)
    }

    /// Loads whether the menu bar item is shown; a value that is not a Bool is replaced by `true` (requirement 8.6).
    private static func loadMenuBarItemShown(from defaults: UserDefaults) -> Bool {
        guard let stored = defaults.object(forKey: Key.showsMenuBarItem) else {
            return true
        }
        if let number = stored as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() {
            return number.boolValue
        }
        defaults.set(true, forKey: Key.showsMenuBarItem)
        return true
    }

    /// Decodes a JSON value; an undecodable stored value is replaced by the encoded fallback.
    private static func loadJSON<Value: Codable>(
        forKey key: String,
        from defaults: UserDefaults,
        fallback: Value
    ) -> Value {
        guard let stored = defaults.object(forKey: key) else {
            return fallback
        }
        if let data = stored as? Data, let value = try? JSONDecoder().decode(Value.self, from: data) {
            return value
        }
        if let data = try? JSONEncoder().encode(fallback) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        return fallback
    }
}
