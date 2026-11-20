extension VariantDefinition {
    /// Schwizzerdüütsch (`de4`): "S'isch" sentence start, fixed phrases for midnight, Znüni, "Viertel ab chueche"
    /// and Zvieri (the latter without final period); the next hour is shown after minute 22.
    static let schwizzerduetsch = VariantDefinition(
        info: VariantInfo(
            id: .de4,
            displayName: "Deutsch (German) - Schwizzerdüütsch",
            samplePhrase: "S'isch viertel vor zwölfi."
        ),
        rolloverThreshold: 22,
        hourWords: [
            "zwölfi", "eis", "zwei", "drüü", "vieri", "foifi", "sächsi", "sibni", "achti", "nüni", "zääni", "elfi",
        ],
        minuteWords: [
            5: "füüf ab",
            10: "zää ab",
            15: "viertel ab",
            20: "zwänzg ab",
            25: "füüf for halbi",
            30: "halbi",
            35: "füüf ab halbi",
            40: "zwänzg vor",
            45: "viertel vor",
            50: "zää vor",
            55: "füüf vor",
        ],
        prepositions: PrepositionTable(
            before: ["grad", "fascht", "churz vor"],
            exact: ["genau", "Punkt", ""],
            after: ["churz nach"]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "Churz vor Mitternacht.",
            WallClockTime(hour: 23, minute: 59): "Churz vor Mitternacht.",
            WallClockTime(hour: 0, minute: 0): "Hippie gschpängschtli zyt.",
            WallClockTime(hour: 0, minute: 1): "S'isch Mitternacht gsi.",
            WallClockTime(hour: 0, minute: 2): "S'isch Mitternacht gsi.",
            WallClockTime(hour: 8, minute: 58): "Z'Nüünizyt.",
            WallClockTime(hour: 8, minute: 59): "Z'Nüünizyt.",
            WallClockTime(hour: 9, minute: 0): "Z'Nüünizyt.",
            WallClockTime(hour: 9, minute: 1): "Z'Nüünizyt.",
            WallClockTime(hour: 9, minute: 2): "Z'Nüünizyt.",
            WallClockTime(hour: 9, minute: 13): "Viertel ab chueche.",
            WallClockTime(hour: 9, minute: 14): "Viertel ab chueche.",
            WallClockTime(hour: 9, minute: 15): "Viertel ab chueche.",
            WallClockTime(hour: 9, minute: 16): "Viertel ab chueche.",
            WallClockTime(hour: 9, minute: 17): "Viertel ab chueche.",
            WallClockTime(hour: 15, minute: 58): "Z'Vierizyt",
            WallClockTime(hour: 15, minute: 59): "Z'Vierizyt",
            WallClockTime(hour: 16, minute: 0): "Z'Vierizyt",
            WallClockTime(hour: 16, minute: 1): "Z'Vierizyt",
            WallClockTime(hour: 16, minute: 2): "Z'Vierizyt",
        ],
        templateRules: [
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("S'isch {{ p }} {{ h }}.")),
            TemplateRule(template: PhraseTemplate("S'isch {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
