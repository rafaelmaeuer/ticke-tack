extension VariantDefinition {
    /// Berner Schwizzerdüütsch (`de6`): "'S isch" sentence start, fixed phrases for midnight, Znüni, "Viertu ab Nüüni",
    /// Zmittag and Zvieri (the latter without final period); the next hour is shown after minute 22.
    static let bernerSchwizzerduetsch = VariantDefinition(
        info: VariantInfo(
            id: .de6,
            displayName: "Deutsch (German) - Berner Schwizzerdüütsch",
            samplePhrase: "'S isch viertu vor zwöufi."
        ),
        rolloverThreshold: 22,
        hourWords: [
            "zwöufi", "eis", "zwöi", "drüü", "vieri", "füfi", "sächsi", "sibni", "achti", "nüüni", "zäni", "eufi",
        ],
        minuteWords: [
            5: "füf ab",
            10: "zä ab",
            15: "viertu ab",
            20: "zwänzg ab",
            25: "füf vor haubi",
            30: "haubi",
            35: "füf ab haubi",
            40: "zwänzg vor",
            45: "viertu vor",
            50: "zä vor",
            55: "füf vor",
        ],
        prepositions: PrepositionTable(
            before: ["grad", "fasch", "bau", "glii", "churz vor"],
            exact: ["genau", "tupfgenau", "Punkt", "grad", ""],
            after: ["churz nach", "nach de", "grad ab de", "ab de"]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "Churz vor Mittrnacht.",
            WallClockTime(hour: 23, minute: 59): "Churz vor Mittrnacht.",
            WallClockTime(hour: 0, minute: 0): "Hippigschpängschtlizyt.",
            WallClockTime(hour: 0, minute: 1): "'S isch Mittrnacht gsi.",
            WallClockTime(hour: 0, minute: 2): "'S isch Mittrnacht gsi.",
            WallClockTime(hour: 8, minute: 58): "Zyt für Znüni.",
            WallClockTime(hour: 8, minute: 59): "Zyt für Znüni.",
            WallClockTime(hour: 9, minute: 0): "Zyt für Znüni.",
            WallClockTime(hour: 9, minute: 1): "Zyt für Znüni.",
            WallClockTime(hour: 9, minute: 2): "Zyt für Znüni.",
            WallClockTime(hour: 9, minute: 13): "Viertu ab Nüüni.",
            WallClockTime(hour: 9, minute: 14): "Viertu ab Nüüni.",
            WallClockTime(hour: 9, minute: 15): "Viertu ab Nüüni.",
            WallClockTime(hour: 9, minute: 16): "Viertu ab Nüüni.",
            WallClockTime(hour: 9, minute: 17): "Viertu ab Nüüni.",
            WallClockTime(hour: 11, minute: 58): "Zyt für Zmittag.",
            WallClockTime(hour: 11, minute: 59): "Zyt für Zmittag.",
            WallClockTime(hour: 12, minute: 0): "Zyt für Zmittag.",
            WallClockTime(hour: 12, minute: 1): "Zyt für Zmittag.",
            WallClockTime(hour: 12, minute: 2): "Zyt für Zmittag.",
            WallClockTime(hour: 15, minute: 58): "Zyt für Zvieri",
            WallClockTime(hour: 15, minute: 59): "Zyt für Zvieri",
            WallClockTime(hour: 16, minute: 0): "Zyt für Zvieri",
            WallClockTime(hour: 16, minute: 1): "Zyt für Zvieri",
            WallClockTime(hour: 16, minute: 2): "Zyt für Zvieri",
        ],
        templateRules: [
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("'S isch {{ p }} {{ h }}.")),
            TemplateRule(template: PhraseTemplate("'S isch {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
