import Testing

/// Proves every bundled reference fixture loads through ``ReferenceFixture/load(_:)``.
@Suite struct ReferenceFixtureTests {
    static let variantIDs = ["de", "de2", "de3", "de4", "de5", "de6", "de7"]

    static let allMinuteKeys: Set<String> = Set(
        (0..<24).flatMap { hour in
            (0..<60).map { minute in
                let hourText = hour < 10 ? "0\(hour)" : "\(hour)"
                let minuteText = minute < 10 ? "0\(minute)" : "\(minute)"
                return "\(hourText):\(minuteText)"
            }
        }
    )

    @Test(arguments: variantIDs)
    func loadsFixtureWithEveryMinute(variantID: String) throws {
        let fixture = try ReferenceFixture.load(variantID)

        #expect(fixture.variant == variantID)
        #expect(fixture.phrases.count == 1440)
        #expect(Set(fixture.phrases.keys) == Self.allMinuteKeys)
        #expect(fixture.phrases.values.allSatisfy { !$0.isEmpty })
    }

    @Test func unknownFixtureThrows() {
        #expect(throws: ReferenceFixture.LoadError.missingResource("unknown")) {
            try ReferenceFixture.load("unknown")
        }
    }
}
