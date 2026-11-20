extension VariantDefinition {
    /// Hessisch (`de7`): six templates chosen in rule order (exact on-the-hour with a tab and "schlach",
    /// on-the-hour, "erum" slightly after, "glaasch" slightly before, "alleweil" at minutes 20 and 50, "jezz"
    /// otherwise); the next hour is shown after minute 22.
    static let hessisch = VariantDefinition(
        info: VariantInfo(
            id: .de7,
            displayName: "Deutsch (German) - Hessisch",
            samplePhrase: "Jezz isses väddel vor zwelf."
        ),
        rolloverThreshold: 22,
        hourWords: [
            "zwelf", "oons", "zwa", "drai", "vier", "finf", "sechs", "sibbe", "acht", "noi", "zeje", "ölf",
        ],
        minuteWords: [
            5: "finf no",
            10: "zeje no",
            15: "väddel no",
            20: "zwannsisch eno",
            25: "finf vor halb",
            30: "halb",
            35: "finf no halb",
            40: "zwannsisch vor",
            45: "väddel vor",
            50: "zeje vor",
            55: "finf vor",
        ],
        prepositions: PrepositionTable(
            before: ["glaasch"],
            exact: ["grad", "", ""],
            after: [""]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "S´iss glaasch Middernacht.",
            WallClockTime(hour: 23, minute: 59): "S´iss glaasch Middernacht.",
            WallClockTime(hour: 0, minute: 0): "S´iss schlaach Middernacht.",
            WallClockTime(hour: 0, minute: 1): "Middernacht is erum.",
            WallClockTime(hour: 0, minute: 2): "Middernacht is erum.",
            WallClockTime(hour: 0, minute: 58): "S´iss glaach oons.",
            WallClockTime(hour: 0, minute: 59): "S´iss oons erum.",
            WallClockTime(hour: 1, minute: 0): "Ei jo s´iss schlaach oons.",
            WallClockTime(hour: 1, minute: 1): "Oons is grad erum.",
            WallClockTime(hour: 1, minute: 2): "S´iss korz eno oons.",
            WallClockTime(hour: 12, minute: 0): "S´iss Middach.",
            WallClockTime(hour: 12, minute: 58): "S´iss korz vor oons.",
            WallClockTime(hour: 12, minute: 59): "Glei isses oons.",
            WallClockTime(hour: 13, minute: 0): "Ei schlaach oons isses.",
            WallClockTime(hour: 13, minute: 1): "Oons is grad erum.",
            WallClockTime(hour: 13, minute: 2): "S´iss korz eno oons.",
        ],
        templateRules: [
            TemplateRule(
                displayedMinutes: [0],
                fuzzyFactors: [.exact],
                template: PhraseTemplate("S´iss\t schlach {{ h }} Uhr.")
            ),
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("S´iss {{ p }} {{ h }} Uhr.")),
            TemplateRule(fuzzyFactors: [.after], template: PhraseTemplate("Jezz isses {{ m }} {{ h }} erum.")),
            TemplateRule(fuzzyFactors: [.before], template: PhraseTemplate("Glaasch isses {{ m }} {{ h }}.")),
            TemplateRule(displayedMinutes: [20, 50], template: PhraseTemplate("Alleweil isses {{ m }} {{ h }}.")),
            TemplateRule(template: PhraseTemplate("Jezz isses {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
