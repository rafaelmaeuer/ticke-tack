extension VariantDefinition {
    /// German, regional (`de`): "viertel" and "dreiviertel" name the next hour; the next hour is shown after minute 12.
    static let germanRegional = VariantDefinition(
        info: VariantInfo(id: .de, displayName: "Deutsch (German)", samplePhrase: "Es ist dreiviertel zwölf."),
        rolloverThreshold: 12,
        hourWords: [
            "zwölf", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf",
        ],
        minuteWords: [
            5: "fünf nach",
            10: "zehn nach",
            15: "viertel",
            20: "zehn vor halb",
            25: "fünf vor halb",
            30: "halb",
            35: "fünf nach halb",
            40: "zehn nach halb",
            45: "dreiviertel",
            50: "zehn vor",
            55: "fünf vor",
        ],
        prepositions: PrepositionTable(
            before: ["gleich", "fast"],
            exact: ["exakt", "genau", "jetzt", ""],
            after: ["circa", "etwa"]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "Es ist gleich Mitternacht.",
            WallClockTime(hour: 23, minute: 59): "Es ist gleich Mitternacht.",
            WallClockTime(hour: 0, minute: 0): "Es ist Mitternacht.",
            WallClockTime(hour: 0, minute: 1): "Es ist nach Mitternacht.",
            WallClockTime(hour: 0, minute: 2): "Es ist nach Mitternacht.",
            WallClockTime(hour: 0, minute: 58): "Es ist demnächst ein Uhr.",
            WallClockTime(hour: 0, minute: 59): "Es ist kurz vor ein Uhr.",
            WallClockTime(hour: 1, minute: 0): "Es ist ein Uhr.",
            WallClockTime(hour: 1, minute: 1): "Es ist kurz nach ein Uhr.",
            WallClockTime(hour: 1, minute: 2): "Es ist kurz nach ein Uhr.",
            WallClockTime(hour: 12, minute: 0): "Es ist Mittag.",
            WallClockTime(hour: 12, minute: 58): "Es ist demnächst ein Uhr.",
            WallClockTime(hour: 12, minute: 59): "Es ist kurz vor ein Uhr.",
            WallClockTime(hour: 13, minute: 0): "Es ist ein Uhr.",
            WallClockTime(hour: 13, minute: 1): "Es ist kurz nach ein Uhr.",
            WallClockTime(hour: 13, minute: 2): "Es ist kurz nach ein Uhr.",
        ],
        templateRules: [
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("Es ist {{ p }} {{ h }} Uhr.")),
            TemplateRule(template: PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
