import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the bundled default font, family resolution and the light system font fallback
/// (requirements 4.1, 4.8, 4.9, 4.14).
@MainActor
@Suite struct FontResolverTests {
    private let resolver = FontResolver()
    private let installedFamily = "Helvetica Neue"
    private let unknownFamily = "No Such Font Family"

    @Test func theAppBundleContainsTheFontAndItsLicenseText() throws {
        let fontURL = try #require(FontResolver.bundledFontURL(in: .main))
        #expect(fontURL.lastPathComponent == "Raleway-Thin.ttf")
        let licenseURL = try #require(
            Bundle.main.url(forResource: "OFL", withExtension: "txt", subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: "OFL", withExtension: "txt")
        )
        let license = try String(contentsOf: licenseURL, encoding: .utf8)
        #expect(license.contains("SIL OPEN FONT LICENSE Version 1.1"))
        #expect(license.contains("Raleway"))
    }

    @Test func theBundledFontRegistersAndNoFamilyResolvesToRalewayThin() throws {
        #expect(resolver.isBundledFontRegistered)
        let nsFont = try #require(resolver.nsFont(family: nil, size: 64))
        #expect(nsFont.fontName == FontResolver.bundledFontName)
        #expect(nsFont.pointSize == 64)
        #expect(resolver.font(family: nil, size: 64) != Font.system(size: 64, weight: .light))
    }

    @Test func registeringTwiceInOneProcessStillSucceeds() {
        #expect(FontResolver(bundle: .main).isBundledFontRegistered)
        #expect(FontResolver(bundle: .main).isBundledFontRegistered)
    }

    @Test func aBundleWithoutTheFontFallsBackToTheLightSystemFont() {
        let testBundle = Bundle(for: BundleMarker.self)
        #expect(FontResolver.bundledFontURL(in: testBundle) == nil)
        let resolverWithoutFont = FontResolver(bundle: testBundle)
        #expect(!resolverWithoutFont.isBundledFontRegistered)
        #expect(resolverWithoutFont.nsFont(family: nil, size: 30) == nil)
        #expect(resolverWithoutFont.font(family: nil, size: 30) == Font.system(size: 30, weight: .light))
    }

    @Test func theSystemFontValueResolvesToTheLightSystemFont() {
        #expect(FontResolver.systemFontFamily == ".SystemFont")
        #expect(resolver.nsFont(family: FontResolver.systemFontFamily, size: 48) == nil)
        #expect(
            resolver.font(family: FontResolver.systemFontFamily, size: 48) == Font.system(size: 48, weight: .light)
        )
    }

    @Test func anUnknownFamilyFallsBackToTheLightSystemFont() {
        #expect(!resolver.isInstalled(unknownFamily))
        #expect(resolver.nsFont(family: unknownFamily, size: 40) == nil)
        #expect(resolver.font(family: unknownFamily, size: 40) == Font.system(size: 40, weight: .light))
    }

    @Test func anInstalledFamilyIsReportedInstalledAndResolvesToThatFamily() throws {
        #expect(resolver.isInstalled(installedFamily))
        let nsFont = try #require(resolver.nsFont(family: installedFamily, size: 64))
        #expect(nsFont.familyName == installedFamily)
        #expect(resolver.font(family: installedFamily, size: 64) != Font.system(size: 64, weight: .light))
    }

    @Test func theFamilyListIsSortedDeduplicatedAndContainsAnInstalledFamily() {
        let families = resolver.availableFamilies()
        #expect(families.contains(installedFamily))
        #expect(Set(families).count == families.count)
        #expect(families == families.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
        #expect(!families.contains { $0.hasPrefix(".") })
    }

    @Test func theFamilyListDoesNotShowTheBundledFamily() {
        let bundledMembers = NSFontManager.shared.availableMembers(ofFontFamily: "Raleway") ?? []
        let isOnlyBundled = bundledMembers.allSatisfy { ($0.first as? String) == FontResolver.bundledFontName }
        if isOnlyBundled {
            #expect(!resolver.availableFamilies().contains("Raleway"))
        }
    }
}

private final class BundleMarker {}
