import Foundation
import Testing
import TimePhraseEngine

@testable import TickeTack

/// Verifies defaults, persistence, per-key validation and observation of `SettingsStore`
/// (requirements 1.10, 3.4, 4.2, 4.7, 4.9, 4.13, 5.3, 5.4, 6.7, 8.4–8.6).
@MainActor @Suite(.serialized) struct SettingsStoreTests {
    private let testDefaults: TestDefaults
    private var defaults: UserDefaults { testDefaults.defaults }

    private static let customStyle = TextStyle(
        fontFamily: "Helvetica Neue",
        fontSize: 120,
        color: RGBAColor(red: 0.2, green: 0.4, blue: 0.6, opacity: 0.8),
        placement: TextPlacement(x: 0.8, y: 0.25)
    )
    private static let customSelection = MonitorSelection.display(id: 4_280_324, name: "LG UltraFine")

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.SettingsStore")
    }

    private func makeStore() -> SettingsStore {
        SettingsStore(defaults: defaults)
    }

    private func storeCustomSettings() {
        let store = makeStore()
        store.variant = .de3
        store.textStyle = Self.customStyle
        store.monitorSelection = Self.customSelection
    }

    // MARK: Defaults

    @Test func anEmptyStoreUsesTheDecidedDefaults() {
        let store = makeStore()
        #expect(SettingsStore.defaultVariant == .de2)
        #expect(store.variant == .de2)
        #expect(store.textStyle == .default)
        #expect(store.textStyle.fontFamily == nil)
        #expect(store.textStyle.fontSize == 96)
        #expect(store.textStyle.color == .white)
        #expect(store.textStyle.placement == .center)
        #expect(store.monitorSelection == .allDisplays)
    }

    // MARK: Persistence

    @Test func everySettingSurvivesANewStoreInstance() {
        storeCustomSettings()
        let restored = makeStore()
        #expect(restored.variant == .de3)
        #expect(restored.textStyle == Self.customStyle)
        #expect(restored.monitorSelection == Self.customSelection)
    }

    @Test func settersWriteImmediatelyInTheDocumentedFormat() throws {
        let store = makeStore()

        store.variant = .de7
        #expect(defaults.string(forKey: "variant") == "de7")

        store.textStyle = Self.customStyle
        #expect(defaults.string(forKey: "fontFamily") == "Helvetica Neue")
        #expect(defaults.double(forKey: "fontSize") == 120)
        let placementData = try #require(defaults.data(forKey: "textPlacement"))
        #expect(try JSONDecoder().decode(TextPlacement.self, from: placementData) == Self.customStyle.placement)
        #expect(defaults.object(forKey: "textPosition") == nil)
        let colorData = try #require(defaults.data(forKey: "textColor"))
        #expect(try JSONDecoder().decode(RGBAColor.self, from: colorData) == Self.customStyle.color)

        store.monitorSelection = Self.customSelection
        let selectionData = try #require(defaults.data(forKey: "monitorSelection"))
        #expect(try JSONDecoder().decode(MonitorSelection.self, from: selectionData) == Self.customSelection)
    }

    @Test func choosingTheDefaultFontRemovesTheStoredFamily() {
        let store = makeStore()
        store.textStyle = Self.customStyle
        store.textStyle.fontFamily = nil
        #expect(defaults.object(forKey: "fontFamily") == nil)
        #expect(makeStore().textStyle.fontFamily == nil)
    }

    @Test func theSystemFontValueSurvivesANewStoreInstance() {
        makeStore().textStyle.fontFamily = FontResolver.systemFontFamily
        #expect(defaults.string(forKey: "fontFamily") == ".SystemFont")
        #expect(makeStore().textStyle.fontFamily == ".SystemFont")
    }

    @Test func aStyleSizeSetOutOfRangeIsStoredClamped() {
        let store = makeStore()
        store.textStyle.fontSize = 500
        #expect(store.textStyle.fontSize == 200)
        #expect(defaults.double(forKey: "fontSize") == 200)
    }

    @Test func anAbsentSingleDisplaySelectionIsKept() {
        let absent = MonitorSelection.display(id: 999_999, name: "Nicht verbunden")
        makeStore().monitorSelection = absent
        #expect(makeStore().monitorSelection == absent)
    }

    // MARK: Validation at load

    @Test func anUnknownStoredVariantFallsBackToDe2AndIsRewritten() {
        storeCustomSettings()
        defaults.set("xx-unknown", forKey: "variant")
        let store = makeStore()
        #expect(store.variant == .de2)
        #expect(defaults.string(forKey: "variant") == "de2")
        #expect(store.textStyle == Self.customStyle)
        #expect(store.monitorSelection == Self.customSelection)
    }

    @Test func anUndecodableColorFallsBackToWhiteWhileOtherSettingsKeepTheirValues() {
        storeCustomSettings()
        defaults.set(Data("not json".utf8), forKey: "textColor")
        let store = makeStore()
        #expect(store.textStyle.color == .white)
        #expect(store.textStyle.fontFamily == Self.customStyle.fontFamily)
        #expect(store.textStyle.fontSize == Self.customStyle.fontSize)
        #expect(store.textStyle.placement == Self.customStyle.placement)
        #expect(store.variant == .de3)
        #expect(store.monitorSelection == Self.customSelection)
        #expect(makeStore().textStyle.color == .white)
    }

    @Test func anUndecodableSelectionFallsBackToAllDisplaysWhileOtherSettingsKeepTheirValues() {
        storeCustomSettings()
        defaults.set(Data(#"{"someDisplay":{}}"#.utf8), forKey: "monitorSelection")
        let store = makeStore()
        #expect(store.monitorSelection == .allDisplays)
        #expect(store.variant == .de3)
        #expect(store.textStyle == Self.customStyle)
        #expect(makeStore().monitorSelection == .allDisplays)
    }

    @Test func anUndecodablePlacementFallsBackToCenterWhileOtherSettingsKeepTheirValues() throws {
        storeCustomSettings()
        defaults.set(Data(#"{"x":"left"}"#.utf8), forKey: "textPlacement")
        let store = makeStore()
        #expect(store.textStyle.placement == .center)
        #expect(store.textStyle.fontSize == Self.customStyle.fontSize)
        #expect(store.variant == .de3)
        let rewritten = try #require(defaults.data(forKey: "textPlacement"))
        #expect(try JSONDecoder().decode(TextPlacement.self, from: rewritten) == .center)
    }

    @Test func anOutOfRangeStoredPlacementIsClampedIntoTheArea() {
        defaults.set(Data(#"{"x":-2,"y":7.5}"#.utf8), forKey: "textPlacement")
        #expect(makeStore().textStyle.placement == TextPlacement(x: 0, y: 1))
    }

    // MARK: Migration of the nine old positions

    @Test(arguments: [
        ("topLeading", 0.0, 0.0), ("top", 0.5, 0.0), ("topTrailing", 1.0, 0.0),
        ("leading", 0.0, 0.5), ("center", 0.5, 0.5), ("trailing", 1.0, 0.5),
        ("bottomLeading", 0.0, 1.0), ("bottom", 0.5, 1.0), ("bottomTrailing", 1.0, 1.0),
    ])
    func anOldPositionLoadsAsItsPointAndIsRewrittenUnderTheNewKey(rawValue: String, x: Double, y: Double) throws {
        let expected = TextPlacement(x: x, y: y)
        defaults.set(rawValue, forKey: "textPosition")

        let store = makeStore()
        #expect(store.textStyle.placement == expected)
        #expect(defaults.object(forKey: "textPosition") == nil)
        let migrated = try #require(defaults.data(forKey: "textPlacement"))
        #expect(try JSONDecoder().decode(TextPlacement.self, from: migrated) == expected)
        #expect(makeStore().textStyle.placement == expected)
    }

    @Test func anUnknownOldPositionIsRemovedAndTheCenterIsUsed() {
        storeCustomSettings()
        defaults.removeObject(forKey: "textPlacement")
        defaults.set("middle", forKey: "textPosition")

        let store = makeStore()
        #expect(store.textStyle.placement == .center)
        #expect(defaults.object(forKey: "textPosition") == nil)
        #expect(store.textStyle.fontSize == Self.customStyle.fontSize)
        #expect(store.variant == .de3)
    }

    @Test func aStoredPlacementWinsOverAStaleOldPositionWhichIsRemoved() {
        storeCustomSettings()
        defaults.set("bottomLeading", forKey: "textPosition")

        #expect(makeStore().textStyle.placement == Self.customStyle.placement)
        #expect(defaults.object(forKey: "textPosition") == nil)
    }

    @Test func anEmptyFontFamilyFallsBackToTheSystemFont() {
        storeCustomSettings()
        defaults.set("", forKey: "fontFamily")
        let store = makeStore()
        #expect(store.textStyle.fontFamily == nil)
        #expect(store.textStyle.fontSize == Self.customStyle.fontSize)
        #expect(defaults.object(forKey: "fontFamily") == nil)
    }

    @Test(arguments: [(500.0, 200.0), (3.0, 12.0)])
    func anOutOfRangeStoredSizeIsClampedWhileOtherSettingsKeepTheirValues(stored: Double, expected: Double) {
        storeCustomSettings()
        defaults.set(stored, forKey: "fontSize")
        let store = makeStore()
        #expect(store.textStyle.fontSize == expected)
        #expect(defaults.double(forKey: "fontSize") == expected)
        #expect(store.textStyle.color == Self.customStyle.color)
        #expect(store.textStyle.placement == Self.customStyle.placement)
        #expect(store.variant == .de3)
        #expect(store.monitorSelection == Self.customSelection)
    }

    @Test func aNonNumericStoredSizeFallsBackTo96() {
        storeCustomSettings()
        defaults.set("big", forKey: "fontSize")
        let store = makeStore()
        #expect(store.textStyle.fontSize == 96)
        #expect(store.variant == .de3)
    }

    // MARK: Menu bar item

    @Test func theMenuBarItemIsShownByDefault() {
        #expect(makeStore().isMenuBarItemShown)
        #expect(defaults.object(forKey: "showsMenuBarItem") == nil)
    }

    @Test func hidingTheMenuBarItemIsWrittenImmediatelyAndSurvivesANewStoreInstance() {
        let store = makeStore()

        store.isMenuBarItemShown = false
        #expect(defaults.object(forKey: "showsMenuBarItem") as? Bool == false)
        #expect(!makeStore().isMenuBarItemShown)

        store.isMenuBarItemShown = true
        #expect(defaults.object(forKey: "showsMenuBarItem") as? Bool == true)
        #expect(makeStore().isMenuBarItemShown)
    }

    @Test(arguments: ["ja", "false"])
    func aNonBoolStoredMenuBarValueIsReplacedByTrueWhileOtherSettingsKeepTheirValues(stored: String) {
        storeCustomSettings()
        defaults.set(stored, forKey: "showsMenuBarItem")

        let store = makeStore()
        #expect(store.isMenuBarItemShown)
        #expect(defaults.object(forKey: "showsMenuBarItem") as? Bool == true)
        #expect(store.variant == .de3)
        #expect(store.textStyle == Self.customStyle)
        #expect(store.monitorSelection == Self.customSelection)
    }

    @Test func aDataStoredMenuBarValueIsReplacedByTrue() {
        defaults.set(Data([0x01]), forKey: "showsMenuBarItem")

        #expect(makeStore().isMenuBarItemShown)
        #expect(defaults.object(forKey: "showsMenuBarItem") as? Bool == true)
    }

    // MARK: Variant at runtime

    @Test func settingAVariantTheCatalogDoesNotKnowIsStoredAsGiven() {
        let unknown = VariantID(rawValue: "xx-unknown")
        #expect(VariantCatalog.info(for: unknown) == nil)
        let store = makeStore()
        store.variant = unknown
        #expect(store.variant == unknown)
        #expect(defaults.string(forKey: "variant") == "xx-unknown")
    }

    @Test func resettingTheVariantRestoresDe2() {
        let store = makeStore()
        store.variant = VariantID(rawValue: "xx-unknown")
        store.resetVariant()
        #expect(store.variant == .de2)
        #expect(defaults.string(forKey: "variant") == "de2")
    }

    // MARK: Observation

    @Test func observersAreNotifiedWhenTheVariantChanges() async {
        let store = makeStore()
        await confirmation { changed in
            withObservationTracking {
                _ = store.variant
            } onChange: {
                changed()
            }
            store.variant = .de5
        }
    }

    @Test func observersAreNotifiedWhenTheTextStyleChanges() async {
        let store = makeStore()
        await confirmation { changed in
            withObservationTracking {
                _ = store.textStyle
            } onChange: {
                changed()
            }
            store.textStyle.placement = TextPlacement(x: 0.1, y: 0.9)
        }
    }

    @Test func observersAreNotifiedWhenTheMenuBarItemVisibilityChanges() async {
        let store = makeStore()
        await confirmation { changed in
            withObservationTracking {
                _ = store.isMenuBarItemShown
            } onChange: {
                changed()
            }
            store.isMenuBarItemShown = false
        }
    }

    @Test func observersAreNotifiedWhenTheMonitorSelectionChanges() async {
        let store = makeStore()
        await confirmation { changed in
            withObservationTracking {
                _ = store.monitorSelection
            } onChange: {
                changed()
            }
            store.monitorSelection = Self.customSelection
        }
    }
}
