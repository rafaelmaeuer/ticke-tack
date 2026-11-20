extension VariantDefinition {
    /// Schwäbisch (`de3`): lowercase "'s isch" sentence start, "etz" three times among the exact softening words,
    /// no "Uhr" on the hour; the next hour is shown after minute 12.
    static let schwaebisch = VariantDefinition(
        info: VariantInfo(
            id: .de3,
            displayName: "Deutsch (German) - Schwäbisch",
            samplePhrase: "'S isch etz dreifirdl zwelfe."
        ),
        rolloverThreshold: 12,
        hourWords: [
            "zwelfe", "ois", "zwoi", "drei", "fiar", "femf", "seggs", "siiba", "achd", "nein", "zea", "elfa",
        ],
        minuteWords: [
            5: "femf noch",
            10: "zea noch",
            15: "firdl",
            20: "zea vor halb",
            25: "femf vor halb",
            30: "halber",
            35: "femf noch halb",
            40: "zea noch halb",
            45: "dreifirdl",
            50: "zea vor",
            55: "femf vor",
        ],
        prepositions: PrepositionTable(
            before: ["glei", "faschd"],
            exact: ["etz", "etz", "etz", ""],
            after: ["um"]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "'s isch glei zwelfe.",
            WallClockTime(hour: 23, minute: 59): "'s isch glei zwelfe.",
            WallClockTime(hour: 0, minute: 0): "'s isch zwelfe.",
            WallClockTime(hour: 0, minute: 1): "'s isch noch zwelfe.",
            WallClockTime(hour: 0, minute: 2): "'s isch noch zwelfe.",
            WallClockTime(hour: 0, minute: 58): "'s isch demnächst ois.",
            WallClockTime(hour: 0, minute: 59): "'s isch kurz vor ois.",
            WallClockTime(hour: 1, minute: 0): "'s isch ois.",
            WallClockTime(hour: 1, minute: 1): "'s isch kurz noch ois.",
            WallClockTime(hour: 1, minute: 2): "'s isch kurz noch ois.",
            WallClockTime(hour: 12, minute: 0): "'s isch Middag.",
            WallClockTime(hour: 12, minute: 58): "'s isch demnächst ois.",
            WallClockTime(hour: 12, minute: 59): "'s isch kurz vor ois.",
            WallClockTime(hour: 13, minute: 0): "'s isch ois.",
            WallClockTime(hour: 13, minute: 1): "'s isch kurz noch ois.",
            WallClockTime(hour: 13, minute: 2): "'s isch kurz noch ois.",
        ],
        templateRules: [
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("'s isch {{ p }} {{ h }}.")),
            TemplateRule(template: PhraseTemplate("'s isch {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
