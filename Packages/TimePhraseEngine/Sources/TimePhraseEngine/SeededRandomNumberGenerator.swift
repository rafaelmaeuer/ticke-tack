/// A reproducible random source built on the SplitMix64 algorithm.
///
/// Two generators created with the same seed produce identical sequences on every platform and run, which makes
/// phrases reproducible in tests and stable for a given minute. Use it with any standard library API that accepts a
/// `RandomNumberGenerator`, such as `randomElement(using:)` or `Int.random(in:using:)`.
///
/// ```swift
/// var generator = SeededRandomNumberGenerator(seed: 42)
/// let word = ["eins", "zwei"].randomElement(using: &generator)
/// ```
///
/// - Note: This generator is not cryptographically secure.
public struct SeededRandomNumberGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    /// Creates a generator whose sequence is fully determined by `seed`.
    ///
    /// - Parameter seed: The initial SplitMix64 state. Equal seeds yield equal sequences.
    public init(seed: UInt64) {
        state = seed
    }

    /// Advances the generator and returns the next 64 random bits.
    ///
    /// - Returns: The next SplitMix64 output.
    public mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
