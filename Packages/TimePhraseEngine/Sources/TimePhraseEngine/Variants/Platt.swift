extension VariantDefinition {
    /// Platt (`de5`): "half" instead of "halwi" before the vowel-initial hours "een", "acht" and "ölben",
    /// no softening word at exact times, "Klock" on the hour; the next hour is shown after minute 22.
    static let platt = VariantDefinition(
        info: VariantInfo(
            id: .de5,
            displayName: "Deutsch (German) - Platt",
            samplePhrase: "Dat is viertel vör twölf."
        ),
        rolloverThreshold: 22,
        hourWords: [
            "twölf", "een", "twee", "dree", "veer", "fief", "süss", "söben", "acht", "negen", "teihn", "ölben",
        ],
        minuteWords: [
            5: "fief na",
            10: "teihn na",
            15: "viertel na",
            20: "twintig na",
            25: "fief vör halwi",
            30: "halwi",
            35: "fief na halwi",
            40: "twintig vör",
            45: "viertel vör",
            50: "teihn vör",
            55: "fief vör",
        ],
        minuteWordOverrides: [
            MinuteWordOverride(
                hourIndices: [1, 8, 11],
                minuteWords: [
                    5: "fief na",
                    10: "teihn na",
                    15: "viertel na",
                    20: "twintig na",
                    25: "fief vör half",
                    30: "half",
                    35: "fief na half",
                    40: "twintig vör",
                    45: "viertel vör",
                    50: "teihn vör",
                    55: "fief vör",
                ]
            )
        ],
        prepositions: PrepositionTable(
            before: ["glieks", "all meist", "ni ganz"],
            exact: [""],
            after: ["kört na"]
        ),
        specialCases: [
            WallClockTime(hour: 23, minute: 58): "Dat is vör Mitternacht.",
            WallClockTime(hour: 23, minute: 59): "Dat is vör Mitternacht.",
            WallClockTime(hour: 0, minute: 0): "Dat is genau Middernacht",
            WallClockTime(hour: 0, minute: 1): "Dat is na Mitternacht.",
            WallClockTime(hour: 0, minute: 2): "Dat is na Mitternacht.",
            WallClockTime(hour: 0, minute: 58): "Glieks ia dat Klock een.",
            WallClockTime(hour: 0, minute: 59): "Glieks ia dat Klock een.",
            WallClockTime(hour: 1, minute: 0): "Jetzt is Klock een.",
            WallClockTime(hour: 1, minute: 1): "Dat ist kört na een.",
            WallClockTime(hour: 1, minute: 2): "Dat ist kört na een.",
            WallClockTime(hour: 12, minute: 0): "Jetzt is Meddag.",
            WallClockTime(hour: 12, minute: 58): "Glieks ia dat Klock een.",
            WallClockTime(hour: 12, minute: 59): "Glieks ia dat Klock een.",
            WallClockTime(hour: 13, minute: 0): "Jetzt is Klock een.",
            WallClockTime(hour: 13, minute: 1): "Dat ist kört na een.",
            WallClockTime(hour: 13, minute: 2): "Dat ist kört na een.",
        ],
        templateRules: [
            TemplateRule(displayedMinutes: [0], template: PhraseTemplate("Dat is {{ p }} Klock {{ h }}.")),
            TemplateRule(template: PhraseTemplate("Dat is {{ p }} {{ m }} {{ h }}.")),
        ]
    )
}
