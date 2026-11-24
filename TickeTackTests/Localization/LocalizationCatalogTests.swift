import Foundation
import Testing

/// Verifies that the German String Catalog is compiled into the app bundle and holds every menu, settings and error
/// string the app uses (requirements 8.2, 8.3).
///
/// Each key is looked up with a sentinel default value: a missing entry returns the sentinel, an existing entry returns
/// its German value.
struct LocalizationCatalogTests {
    private static let sentinel = "__missing__"

    /// The sample keys named in the design.
    private static let sampleKeys = ["Einstellungen…", "TickeTack beenden", "Alle Monitore"]

    /// Every localized literal in the app sources, with interpolations in their catalog key form.
    private static let allKeys = [
        // Menu bar menu
        "Einstellungen…",
        "TickeTack beenden",
        // Settings window
        "TickeTack Einstellungen",
        "Design",
        "Sprache",
        "Allgemein",
        // Design tab
        "Schrift",
        "Raleway Thin (Standard)",
        "Systemschrift",
        "Schriftgröße",
        "Textfarbe",
        "Position",
        "%lld Punkt",
        "%lld pt",
        "oben links",
        "oben Mitte",
        "oben rechts",
        "Mitte links",
        "Mitte",
        "Mitte rechts",
        "unten links",
        "unten Mitte",
        "unten rechts",
        "Mit den Pfeiltasten verschieben",
        "Nach oben",
        "Nach unten",
        // General tab
        "Monitorauswahl",
        "Alle Monitore",
        "%@ (nicht verbunden)",
        "TickeTack beim Anmelden öffnen",
        "Das Öffnen beim Anmelden muss in den Systemeinstellungen erlaubt werden.",
        "Systemeinstellungen öffnen",
        "Fehler: %@",
        "Symbol in der Menüleiste anzeigen",
        "Ist das Symbol ausgeblendet, öffne TickeTack erneut, zum Beispiel über Spotlight, "
            + "um diese Einstellungen zu zeigen.",
        // Login item errors
        "Anmeldeobjekt konnte nicht geändert werden.",
    ]

    @Test func theDevelopmentLocalizationIsGerman() {
        #expect(Bundle.main.developmentLocalization == "de")
    }

    @Test(arguments: sampleKeys)
    func sampleKeysAreInTheCompiledCatalog(key: String) {
        #expect(Bundle.main.localizedString(forKey: key, value: Self.sentinel, table: nil) != Self.sentinel)
    }

    @Test(arguments: allKeys)
    func everyAppStringIsInTheCompiledCatalog(key: String) {
        let value = Bundle.main.localizedString(forKey: key, value: Self.sentinel, table: nil)

        #expect(value != Self.sentinel)
        #expect(!value.isEmpty)
    }

    @Test func theCompiledCatalogHoldsNoUnusedEntries() throws {
        let url = try #require(Bundle.main.url(forResource: "Localizable", withExtension: "strings"))
        let table = try #require(NSDictionary(contentsOf: url) as? [String: String])

        #expect(Set(table.keys) == Set(Self.allKeys))
    }
}
