import Testing

/// A deterministic generator that returns a fixed sequence of values, repeating it when exhausted.
private struct FixedSequenceGenerator: RandomNumberGenerator {
    let values: [UInt64]
    var index = 0

    mutating func next() -> UInt64 {
        let value = values[index % values.count]
        index += 1
        return value
    }
}

/// Proves ``CountingRandomNumberGenerator`` forwards draws and counts them exactly.
@Suite struct CountingRandomNumberGeneratorTests {
    @Test func startsWithZeroDraws() {
        let generator = CountingRandomNumberGenerator(wrapping: FixedSequenceGenerator(values: [1]))

        #expect(generator.drawCount == 0)
    }

    @Test(arguments: [1, 2, 5, 17])
    func countsEveryDraw(drawTotal: Int) {
        var generator = CountingRandomNumberGenerator(wrapping: FixedSequenceGenerator(values: [7, 8, 9]))

        for _ in 0..<drawTotal {
            _ = generator.next()
        }

        #expect(generator.drawCount == drawTotal)
    }

    @Test func forwardsValuesOfWrappedGenerator() {
        var generator = CountingRandomNumberGenerator(wrapping: FixedSequenceGenerator(values: [3, 1, 4, 1, 5]))

        let drawn = (0..<5).map { _ in generator.next() }

        #expect(drawn == [3, 1, 4, 1, 5])
        #expect(generator.drawCount == 5)
    }
}
