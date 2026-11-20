import Testing

import TimePhraseEngine

/// Proves ``SeededRandomNumberGenerator`` is a reproducible SplitMix64 source usable through the public API
/// (requirements 2.3, 2.4, 7.4).
@Suite struct SeededRandomNumberGeneratorTests {
    /// The first outputs of SplitMix64 for seed 0, as published with the reference implementation `splitmix64.c`.
    private static let seedZeroReference: [UInt64] = [
        0xE220_A839_7B1D_CDAF,
        0x6E78_9E6A_A1B9_65F4,
        0x06C4_5D18_8009_454F,
        0xF88B_B8A8_724C_81EC,
        0x1B39_896A_51A8_749B,
    ]

    private static func outputs(seed: UInt64, count: Int) -> [UInt64] {
        var generator = SeededRandomNumberGenerator(seed: seed)
        return (0..<count).map { _ in generator.next() }
    }

    @Test func seedZeroMatchesPublishedSplitMix64Values() {
        #expect(Self.outputs(seed: 0, count: Self.seedZeroReference.count) == Self.seedZeroReference)
    }

    @Test(arguments: [0, 1, 42, 0xDEAD_BEEF, UInt64.max] as [UInt64])
    func equalSeedsGiveEqualSequences(seed: UInt64) {
        #expect(Self.outputs(seed: seed, count: 64) == Self.outputs(seed: seed, count: 64))
    }

    @Test func differentSeedsGiveDifferentSequences() {
        #expect(Self.outputs(seed: 1, count: 8) != Self.outputs(seed: 2, count: 8))
    }

    @Test func worksWithStandardLibraryRandomAPIs() {
        var first = SeededRandomNumberGenerator(seed: 7)
        var second = SeededRandomNumberGenerator(seed: 7)
        let words = ["eins", "zwei", "drei", "vier", "fünf"]

        let firstPicks = (0..<32).map { _ in words.randomElement(using: &first) }
        let secondPicks = (0..<32).map { _ in words.randomElement(using: &second) }
        #expect(firstPicks == secondPicks)

        let number = Int.random(in: 0..<10, using: &first)
        #expect((0..<10).contains(number))
        #expect(Bool.random(using: &first) == Bool.random(using: &second))
    }

    @Test func isSendable() {
        let generator: any Sendable = SeededRandomNumberGenerator(seed: 3)
        #expect(generator is SeededRandomNumberGenerator)
    }
}
