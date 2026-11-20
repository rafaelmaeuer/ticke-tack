import AppKit
import SwiftUI
import Testing
import TimePhraseEngine

@testable import TickeTack

/// Verifies the hosted language tab: it lists the engine's variants in catalog order and its selection writes to
/// the settings store immediately (requirements 5.1–5.3, 5.5, 8.7).
@MainActor @Suite(.serialized) struct LanguageSettingsViewTests {
    private let testDefaults: TestDefaults
    private var defaults: UserDefaults { testDefaults.defaults }

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.LanguageSettingsView")
    }

    private func makeStore() -> SettingsStore {
        SettingsStore(defaults: defaults)
    }

    // MARK: Hosting

    @Test func theHostedTabLaysOutWithAnIsolatedStore() {
        let settings = makeStore()
        let hostingView = NSHostingView(rootView: LanguageSettingsView(settings: settings))
        hostingView.frame = CGRect(x: 0, y: 0, width: 480, height: 600)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    // MARK: Rows

    @Test func theRowsMatchTheEngineCatalogInCountAndOrder() {
        let view = LanguageSettingsView(settings: makeStore())

        #expect(!view.variants.isEmpty)
        #expect(view.variants.count == VariantCatalog.all.count)
        #expect(view.variants.map(\.id) == VariantCatalog.all.map(\.id))
        #expect(view.variants.map(\.displayName) == VariantCatalog.all.map(\.displayName))
        #expect(view.variants.map(\.samplePhrase) == VariantCatalog.all.map(\.samplePhrase))
    }

    @Test func eachRowsAccessibilityLabelCombinesNameAndSample() {
        for variant in VariantCatalog.all {
            let label = LanguageSettingsView.accessibilityLabel(for: variant)
            #expect(label.contains(variant.displayName))
            #expect(label.contains(variant.samplePhrase))
        }
    }

    @Test func variantsWithTheSameNameHaveDistinctAccessibilityLabels() {
        let labels = VariantCatalog.all.map(LanguageSettingsView.accessibilityLabel(for:))
        #expect(Set(labels).count == labels.count)
    }

    // MARK: Selection

    @Test func theSelectionShowsTheStoredVariant() {
        let settings = makeStore()
        let view = LanguageSettingsView(settings: settings)

        #expect(view.selectionBinding.wrappedValue == SettingsStore.defaultVariant)
        settings.variant = .de5
        #expect(view.selectionBinding.wrappedValue == .de5)
    }

    @Test func selectingEveryRowWritesThroughToTheStore() throws {
        let settings = makeStore()
        let view = LanguageSettingsView(settings: settings)

        for variant in view.variants.reversed() {
            view.selectionBinding.wrappedValue = variant.id
            #expect(settings.variant == variant.id)
            #expect(defaults.string(forKey: "variant") == variant.id.rawValue)
        }
        let first = try #require(view.variants.first)
        #expect(makeStore().variant == first.id)
    }

    @Test func clearingTheSelectionKeepsTheStoredVariant() {
        let settings = makeStore()
        let view = LanguageSettingsView(settings: settings)
        settings.variant = .de3

        view.selectionBinding.wrappedValue = nil

        #expect(settings.variant == .de3)
        #expect(view.selectionBinding.wrappedValue == .de3)
    }
}
