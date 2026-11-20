import Testing

@testable import TimePhraseEngine

/// Proves rounding, fuzzy factor, hour rollover and the 12-hour index of ``FuzzyTime`` (requirements 1.1 to 1.5, 1.7).
@Suite struct FuzzyTimeTests {
    /// Expected displayed minute for each wall-clock minute 0 to 59, written out explicitly.
    private static let expectedDisplayedMinutes: [Int] = [
        0, 0, 0, 5, 5, 5, 5, 5, 10, 10,
        10, 10, 10, 15, 15, 15, 15, 15, 20, 20,
        20, 20, 20, 25, 25, 25, 25, 25, 30, 30,
        30, 30, 30, 35, 35, 35, 35, 35, 40, 40,
        40, 40, 40, 45, 45, 45, 45, 45, 50, 50,
        50, 50, 50, 55, 55, 55, 55, 55, 0, 0,
    ]

    /// Expected fuzzy factor for each wall-clock minute 0 to 59, by the pattern exact, after, after, before, before.
    private static let expectedFactorsPerFiveMinutes: [FuzzyFactor] = [.exact, .after, .after, .before, .before]

    @Test(arguments: 0..<60)
    func displayedMinuteAndFactorForEveryMinute(minute: Int) {
        let time = FuzzyTime(wallClock: WallClockTime(hour: 10, minute: minute), rolloverThreshold: 22)

        #expect(time.displayedMinute == Self.expectedDisplayedMinutes[minute])
        #expect(time.fuzzyFactor == Self.expectedFactorsPerFiveMinutes[minute % 5])
    }

    @Test func explicitRoundingAndFactorCases() {
        let cases: [(minute: Int, displayed: Int, factor: FuzzyFactor)] = [
            (0, 0, .exact), (1, 0, .after), (2, 0, .after), (3, 5, .before), (4, 5, .before),
            (5, 5, .exact), (28, 30, .before), (30, 30, .exact), (32, 30, .after), (57, 55, .after),
            (58, 0, .before), (59, 0, .before),
        ]
        for testCase in cases {
            let time = FuzzyTime(wallClock: WallClockTime(hour: 3, minute: testCase.minute), rolloverThreshold: 12)
            #expect(time.displayedMinute == testCase.displayed, "minute \(testCase.minute)")
            #expect(time.fuzzyFactor == testCase.factor, "minute \(testCase.minute)")
        }
    }

    @Test func fuzzyFactorRawValuesMatchOriginal() {
        #expect(FuzzyFactor.before.rawValue == -1)
        #expect(FuzzyFactor.exact.rawValue == 0)
        #expect(FuzzyFactor.after.rawValue == 1)
        #expect(FuzzyFactor.allCases.count == 3)
    }

    @Test(arguments: [
        (threshold: 12, minute: 12, expectedHourIndex: 4),
        (threshold: 12, minute: 13, expectedHourIndex: 5),
        (threshold: 22, minute: 13, expectedHourIndex: 4),
        (threshold: 22, minute: 22, expectedHourIndex: 4),
        (threshold: 22, minute: 23, expectedHourIndex: 5),
    ])
    func rollsOverOnlyPastThreshold(threshold: Int, minute: Int, expectedHourIndex: Int) {
        let time = FuzzyTime(wallClock: WallClockTime(hour: 4, minute: minute), rolloverThreshold: threshold)

        #expect(time.hourIndex == expectedHourIndex)
    }

    @Test(arguments: [12, 22])
    func hour23RollsOverToTwelveIndex(threshold: Int) {
        let beforeRollover = FuzzyTime(
            wallClock: WallClockTime(hour: 23, minute: threshold),
            rolloverThreshold: threshold
        )
        let afterRollover = FuzzyTime(
            wallClock: WallClockTime(hour: 23, minute: threshold + 1),
            rolloverThreshold: threshold
        )

        #expect(beforeRollover.hourIndex == 11)
        #expect(afterRollover.hourIndex == 0)
    }

    @Test(arguments: [0, 12])
    func midnightAndNoonMapToTwelveIndex(hour: Int) {
        let time = FuzzyTime(wallClock: WallClockTime(hour: hour, minute: 0), rolloverThreshold: 12)

        #expect(time.hourIndex == 0)
    }

    @Test(arguments: [12, 22])
    func everyMinuteOfTheDayKeepsInvariants(threshold: Int) {
        for hour in 0..<24 {
            for minute in 0..<60 {
                let time = FuzzyTime(wallClock: WallClockTime(hour: hour, minute: minute), rolloverThreshold: threshold)
                let displayedHour = minute > threshold ? (hour + 1) % 24 : hour
                let distance = (time.displayedMinute - minute + 60) % 60
                let signedDistance = distance > 30 ? distance - 60 : distance

                #expect(time.displayedMinute % 5 == 0 && (0..<60).contains(time.displayedMinute))
                #expect(abs(signedDistance) <= 2, "\(hour):\(minute)")
                #expect(time.fuzzyFactor.rawValue == -signedDistance.signum(), "\(hour):\(minute)")
                #expect(time.hourIndex == displayedHour % 12, "\(hour):\(minute)")
                #expect((0..<12).contains(time.hourIndex))
            }
        }
    }
}
