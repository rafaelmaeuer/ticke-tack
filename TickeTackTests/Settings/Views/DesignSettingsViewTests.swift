import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the hosted design tab and that its bindings write to the settings store immediately
/// (requirements 4.1–4.4, 4.7, 8.4, 8.7).
@MainActor @Suite(.serialized) struct DesignSettingsViewTests {
    private let testDefaults: TestDefaults
    private var defaults: UserDefaults { testDefaults.defaults }

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.DesignSettingsView")
    }

    private let main = ScreenDescriptor.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)
    private let external = ScreenDescriptor.fake(id: 2, name: "Studio Display")
    private var screenProvider: FakeScreenProvider { FakeScreenProvider(screens: [main, external]) }

    private func makeStore() -> SettingsStore {
        SettingsStore(defaults: defaults)
    }

    // MARK: Hosting

    @Test func theHostedTabLaysOutWithAnIsolatedStore() {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)
        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = CGRect(x: 0, y: 0, width: 480, height: 600)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func theHostedTabLaysOutWithoutDisplays() {
        let view = DesignSettingsView(settings: makeStore(), screenProvider: FakeScreenProvider())
        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = CGRect(x: 0, y: 0, width: 480, height: 600)
        hostingView.layoutSubtreeIfNeeded()

        #expect(view.previewScreen == nil)
        #expect(hostingView.fittingSize.height > 0)
    }

    // MARK: Position

    @Test func thePreviewShowsTheDisplayOfTheMonitorSelection() {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)

        #expect(view.previewScreen == main)

        settings.monitorSelection = .display(id: 2, name: "Studio Display")
        #expect(view.previewScreen == external)
    }

    // MARK: Size

    @Test func settingTheSizeWritesThroughAndClampsToTheAllowedRange() {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)

        view.fontSizeBinding.wrappedValue = 100
        #expect(settings.textStyle.fontSize == 100)
        #expect(defaults.double(forKey: "fontSize") == 100)

        view.fontSizeBinding.wrappedValue = 500
        #expect(settings.textStyle.fontSize == TextStyle.sizeRange.upperBound)
        #expect(defaults.double(forKey: "fontSize") == 200)

        view.fontSizeBinding.wrappedValue = 3
        #expect(view.fontSizeBinding.wrappedValue == TextStyle.sizeRange.lowerBound)
        #expect(makeStore().textStyle.fontSize == 12)
    }

    @Test func aFractionalSizeFromTheSliderIsRoundedToWholePoints() {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)

        view.fontSizeBinding.wrappedValue = 63.6
        #expect(settings.textStyle.fontSize == 64)

        view.fontSizeBinding.wrappedValue = 80.2
        #expect(settings.textStyle.fontSize == 80)
    }

    // MARK: Color

    @Test func settingTheColorStoresItsComponentsIncludingOpacity() throws {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)

        view.colorBinding.wrappedValue = Color(.sRGB, red: 0.2, green: 0.4, blue: 0.6, opacity: 0.5)

        let stored = makeStore().textStyle.color
        #expect(abs(stored.red - 0.2) < 0.01)
        #expect(abs(stored.green - 0.4) < 0.01)
        #expect(abs(stored.blue - 0.6) < 0.01)
        #expect(abs(stored.opacity - 0.5) < 0.01)
        #expect(settings.textStyle.color == stored)
    }

    // MARK: Family

    @Test func anEmptyStoreShowsTheBundledDefaultFont() {
        let view = DesignSettingsView(settings: makeStore(), screenProvider: screenProvider)
        #expect(view.fontFamilyBinding.wrappedValue == nil)
        #expect(defaults.object(forKey: "fontFamily") == nil)
    }

    @Test func choosingTheSystemFontAnInstalledFamilyAndTheDefaultWritesThrough() {
        let settings = makeStore()
        let view = DesignSettingsView(settings: settings, screenProvider: screenProvider)

        view.fontFamilyBinding.wrappedValue = FontResolver.systemFontFamily
        #expect(settings.textStyle.fontFamily == ".SystemFont")
        #expect(defaults.string(forKey: "fontFamily") == ".SystemFont")
        #expect(makeStore().textStyle.fontFamily == ".SystemFont")

        view.fontFamilyBinding.wrappedValue = "Helvetica Neue"
        #expect(settings.textStyle.fontFamily == "Helvetica Neue")
        #expect(defaults.string(forKey: "fontFamily") == "Helvetica Neue")

        view.fontFamilyBinding.wrappedValue = nil
        #expect(settings.textStyle.fontFamily == nil)
        #expect(defaults.object(forKey: "fontFamily") == nil)
        #expect(makeStore().textStyle.fontFamily == nil)
    }

    @Test func theFamilyOptionsListInstalledFamiliesAndKeepAStoredMissingFamily() {
        let installed = ["Avenir", "Helvetica Neue"]

        #expect(DesignSettingsView.familyOptions(installed: installed, stored: nil) == installed)
        #expect(DesignSettingsView.familyOptions(installed: installed, stored: "Avenir") == installed)
        #expect(
            DesignSettingsView.familyOptions(installed: installed, stored: "Gone Sans")
                == ["Avenir", "Helvetica Neue", "Gone Sans"]
        )
    }

    @Test func theFamilyOptionsNeverListTheSystemFontValue() {
        let installed = ["Avenir", "Helvetica Neue"]

        #expect(
            DesignSettingsView.familyOptions(installed: installed, stored: FontResolver.systemFontFamily) == installed
        )
        #expect(!DesignSettingsView.familyOptions(installed: installed, stored: nil).contains(".SystemFont"))
    }

    @Test func theTabOffersTheInstalledFamilies() {
        let view = DesignSettingsView(settings: makeStore(), screenProvider: screenProvider)
        #expect(view.fontFamilies == FontResolver().availableFamilies())
    }
}
