import Testing

@testable import TimePhraseEngine

/// Proves parsing, placeholder detection and rendering of ``PhraseTemplate`` (requirements 3.2, 3.3, 4.4).
@Suite struct PhraseTemplateTests {
    @Test func parsesPlaceholdersWithInnerSpaces() {
        let template = PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")

        #expect(
            template.segments == [
                .text("Es ist "), .preposition, .text(" "), .minutes, .text(" "), .hour, .text("."),
            ]
        )
    }

    @Test func parsesPlaceholdersWithoutInnerSpaces() {
        let template = PhraseTemplate("Es ist {{p}} {{m}} {{h}}.")

        #expect(
            template.segments == [
                .text("Es ist "), .preposition, .text(" "), .minutes, .text(" "), .hour, .text("."),
            ]
        )
    }

    @Test func parsesPlaceholdersWithUnevenAndMultipleInnerSpaces() {
        let template = PhraseTemplate("{{p  }}{{   h}}")

        #expect(template.segments == [.preposition, .hour])
    }

    @Test func onTheHourTemplateHasNoMinutesSegment() {
        let template = PhraseTemplate("Es ist {{ p }} {{ h }} Uhr.")

        #expect(template.segments == [.text("Es ist "), .preposition, .text(" "), .hour, .text(" Uhr.")])
    }

    @Test func unknownPlaceholdersStayLiteral() {
        let template = PhraseTemplate("A {{ x }} B {{hour}} C {{ h }}")

        #expect(template.segments == [.text("A {{ x }} B {{hour}} C "), .hour])
    }

    @Test func malformedPlaceholdersStayLiteral() {
        let patterns = ["{{ p }", "{{ }}", "{{ p q }}", "{{ - }}", "{ p }", "{{"]
        for pattern in patterns {
            #expect(PhraseTemplate(pattern).segments == [.text(pattern)], "pattern \(pattern)")
        }
    }

    @Test func extraOpeningBraceStaysLiteralBeforePlaceholder() {
        let template = PhraseTemplate("{{{ h }}")

        #expect(template.segments == [.text("{"), .hour])
    }

    @Test func emptyPatternHasNoSegments() {
        #expect(PhraseTemplate("").segments.isEmpty)
    }

    @Test func detectsPrepositionPlaceholder() {
        #expect(PhraseTemplate("Es ist {{ p }} {{ h }}.").containsPreposition)
        #expect(PhraseTemplate("{{p}}").containsPreposition)
        #expect(!PhraseTemplate("Es ist {{ m }} {{ h }}.").containsPreposition)
        #expect(!PhraseTemplate("Es ist {{ x }} {{ h }}.").containsPreposition)
        #expect(!PhraseTemplate("p {{ P }} {{ h }}").containsPreposition)
    }

    @Test func rendersSuppliedWordsInOrder() {
        let template = PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")

        let phrase = template.render(preposition: "kurz nach", minutes: "halb", hour: "vier")

        #expect(phrase == "Es ist kurz nach halb vier.")
    }

    @Test func renderingKeepsWhitespaceForTheComposerToNormalize() {
        let template = PhraseTemplate("Es ist {{ p }} {{ m }} {{ h }}.")

        let phrase = template.render(preposition: "", minutes: "halb", hour: "vier")

        #expect(phrase == "Es ist  halb vier.")
    }

    @Test func rendersRepeatedPlaceholdersEachTime() {
        let template = PhraseTemplate("{{ h }} und {{ h }}")

        #expect(template.render(preposition: "", minutes: "", hour: "eins") == "eins und eins")
    }

    @Test func templateWithTabCharacterKeepsTabAsLiteralText() {
        let template = PhraseTemplate("Es ist\t{{ p }} {{ h }}.")

        #expect(template.segments == [.text("Es ist\t"), .preposition, .text(" "), .hour, .text(".")])
        #expect(template.containsPreposition)
        #expect(template.render(preposition: "gleich", minutes: "", hour: "drei") == "Es ist\tgleich drei.")
    }

    @Test func tabCountsAsInnerPlaceholderWhitespace() {
        let template = PhraseTemplate("{{\tm\t}} {{ \th}}")

        #expect(template.segments == [.minutes, .text(" "), .hour])
    }

    @Test func templatesWithEqualPatternsAreEqual() {
        #expect(PhraseTemplate("{{ h }} Uhr") == PhraseTemplate("{{h}} Uhr"))
        #expect(PhraseTemplate("{{ h }} Uhr") != PhraseTemplate("{{ m }} Uhr"))
    }
}
