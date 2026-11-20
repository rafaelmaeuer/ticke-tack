/// Wraps a random number generator and counts how many values were drawn from it.
struct CountingRandomNumberGenerator<Base: RandomNumberGenerator>: RandomNumberGenerator {
    /// Number of `next()` calls made so far.
    private(set) var drawCount = 0

    private var base: Base

    /// Creates a counting generator that forwards every draw to `base`.
    ///
    /// - Parameter base: The generator supplying the values.
    init(wrapping base: Base) {
        self.base = base
    }

    /// Draws the next value from the wrapped generator and increments ``drawCount``.
    mutating func next() -> UInt64 {
        drawCount += 1
        return base.next()
    }
}
