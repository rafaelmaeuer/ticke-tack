/// A sentence pattern of the original, parsed into literal text and the `{{ p }}`, `{{ m }}` and `{{ h }}` placeholders.
///
/// Parsing mirrors the original's `/\{\{\s*(\w+)\s*\}\}/g`: inner whitespace is optional, and a well-formed
/// placeholder with an unknown token stays literal text.
struct PhraseTemplate: Sendable, Equatable {
    /// One part of a parsed template.
    enum Segment: Sendable, Equatable {
        /// Literal text, copied unchanged into the rendered sentence.
        case text(String)
        /// The softening word placeholder `{{ p }}`.
        case preposition
        /// The minute expression placeholder `{{ m }}`.
        case minutes
        /// The hour word placeholder `{{ h }}`.
        case hour
    }

    /// The parsed segments in pattern order; adjacent literal text is merged into one segment.
    let segments: [Segment]

    /// Whether the template contains the softening word placeholder `{{ p }}`.
    var containsPreposition: Bool {
        segments.contains(.preposition)
    }

    /// Parses a sentence pattern; parsing never fails.
    ///
    /// - Parameter pattern: The pattern text, for example `"Es ist {{ p }} {{ m }} {{ h }}."`.
    init(_ pattern: String) {
        let characters = Array(pattern)
        var parsed: [Segment] = []
        var literal = ""
        var index = 0
        while index < characters.count {
            if let match = Self.placeholder(in: characters, at: index) {
                if let placeholder = Self.segment(forToken: match.token) {
                    if !literal.isEmpty {
                        parsed.append(.text(literal))
                        literal = ""
                    }
                    parsed.append(placeholder)
                } else {
                    literal.append(contentsOf: characters[index..<match.end])
                }
                index = match.end
            } else {
                literal.append(characters[index])
                index += 1
            }
        }
        if !literal.isEmpty {
            parsed.append(.text(literal))
        }
        segments = parsed
    }

    /// Renders the template with the supplied words.
    ///
    /// Whitespace is kept as is; collapsing whitespace runs and trimming is owned by the phrase composer.
    ///
    /// - Parameters:
    ///   - preposition: The softening word for `{{ p }}`, possibly empty.
    ///   - minutes: The minute expression for `{{ m }}`.
    ///   - hour: The hour word for `{{ h }}`.
    /// - Returns: The template text with every placeholder replaced.
    func render(preposition: String, minutes: String, hour: String) -> String {
        segments.reduce(into: "") { result, segment in
            switch segment {
            case .text(let text):
                result += text
            case .preposition:
                result += preposition
            case .minutes:
                result += minutes
            case .hour:
                result += hour
            }
        }
    }

    /// Maps a placeholder token to its segment; `nil` for tokens the original leaves unreplaced.
    private static func segment(forToken token: String) -> Segment? {
        switch token {
        case "p":
            .preposition
        case "m":
            .minutes
        case "h":
            .hour
        default:
            nil
        }
    }

    /// Matches `\{\{\s*(\w+)\s*\}\}` at `start`, returning the token and the index after the closing braces.
    private static func placeholder(in characters: [Character], at start: Int) -> (token: String, end: Int)? {
        guard start + 1 < characters.count, characters[start] == "{", characters[start + 1] == "{" else {
            return nil
        }
        var index = start + 2
        while index < characters.count, characters[index].isWhitespace {
            index += 1
        }
        var token = ""
        while index < characters.count, isWordCharacter(characters[index]) {
            token.append(characters[index])
            index += 1
        }
        guard !token.isEmpty else {
            return nil
        }
        while index < characters.count, characters[index].isWhitespace {
            index += 1
        }
        guard index + 1 < characters.count, characters[index] == "}", characters[index + 1] == "}" else {
            return nil
        }
        return (token, index + 2)
    }

    /// Whether a character belongs to the JavaScript `\w` class: ASCII letters, digits and underscore.
    private static func isWordCharacter(_ character: Character) -> Bool {
        character == "_" || (character.isASCII && (character.isLetter || character.isNumber))
    }
}
