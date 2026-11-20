import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies family resolution with the light system font fallback (requirements 4.1, 4.8, 4.9).
@MainActor
@Suite struct FontResolverTests {
    private let resolver = FontResolver()
    private let installedFamily = "Helvetica Neue"

    @Test func noFamilyResolvesToTheLightSystemFont() {
        #expect(resolver.font(family: nil, size: 64) == Font.system(size: 64, weight: .light))
    }

    @Test func anUnknownFamilyFallsBackToTheLightSystemFont() {
        #expect(!resolver.isInstalled("No Such Font Family"))
        #expect(resolver.font(family: "No Such Font Family", size: 40) == Font.system(size: 40, weight: .light))
    }

    @Test func anInstalledFamilyIsReportedInstalledAndResolvesToThatFamily() {
        #expect(resolver.isInstalled(installedFamily))
        #expect(resolver.font(family: installedFamily, size: 64) != Font.system(size: 64, weight: .light))
    }

    @Test func theFamilyListIsSortedDeduplicatedAndContainsAnInstalledFamily() {
        let families = resolver.availableFamilies()
        #expect(families.contains(installedFamily))
        #expect(Set(families).count == families.count)
        #expect(families == families.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
        #expect(!families.contains { $0.hasPrefix(".") })
    }
}
