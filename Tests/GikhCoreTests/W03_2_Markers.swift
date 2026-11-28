// W03.2: bidi markers between tokens are removed; a marker inside a name is an error. Also the
// other invisible characters in code (task 0026's default) and the markers that stay as text.
// Plan: docs/w03-test-plan.md section 3. Inputs are in the escaped notation (W03.decode).
// Positions are TextPosition(offset, utf8Offset, line, column): Hebrew letters are 2 UTF-8 bytes,
// the markers 3.

import Testing
import GikhCore

@Suite struct W03_2_Markers {

    // MARK: 3.1 Removed between tokens

    @Test func theDesignDocExampleLosesAllFiveMarkers() throws {
        let input = "⟨RLM⟩    ⟨RLI⟩לאז ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩"
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)

        expectScalars(lexed.output, "    let ארט = Locale(״קענונג: קאד)", "lexed.output")
        w03CheckInvariants(lexed, input: decoded, "design doc example")

        // Exactly five marker tokens, at the planned positions.
        let markers = lexed.tokens.filter { $0.kind == .marker }
        #expect(markers.count == 5)
        let expected: [(UInt32, TextPosition)] = [
            (0x200F, pos(0, 0, 1, 1)),
            (0x2067, pos(5, 7, 1, 6)),
            (0x2066, pos(16, 26, 1, 17)),
            (0x2069, pos(23, 35, 1, 24)),
            (0x2069, pos(38, 62, 1, 39)),
        ]
        if markers.count == 5 {
            for (marker, want) in zip(markers, expected) {
                #expect(scalars(marker.text) == [want.0], "marker text \(fp(marker))")
                #expect(fp(marker.range.start) == fp(want.1), "marker \(fp(marker))")
                #expect(marker.output.isEmpty)
                #expect(marker.keywordSpelling == nil)
            }
        }

        // The whole token list, in order: kind, text, output.
        let wanted: [(ModeBTokenKind, String, String)] = [
            (.marker, "⟨RLM⟩", ""),
            (.whitespace, "    ", "    "),
            (.marker, "⟨RLI⟩", ""),
            (.word, "לאז", "let"),
            (.whitespace, " ", " "),
            (.word, "ארט", "ארט"),
            (.whitespace, " ", " "),
            (.operator, "=", "="),
            (.whitespace, " ", " "),
            (.marker, "⟨LRI⟩", ""),
            (.word, "Locale", "Locale"),
            (.marker, "⟨PDI⟩", ""),
            (.punctuation, "(", "("),
            (.word, "״קענונג", "״קענונג"),
            (.punctuation, ":", ":"),
            (.whitespace, " ", " "),
            (.word, "קאד", "קאד"),
            (.punctuation, ")", ")"),
            (.marker, "⟨PDI⟩", ""),
        ]
        #expect(lexed.tokens.map(\.kind) == wanted.map(\.0))
        #expect(
            lexed.tokens.map { fp($0.text) } == (try wanted.map { fp(try W03.decode($0.1)) }),
            "token texts")
        #expect(
            lexed.tokens.map { fp($0.output) } == (try wanted.map { fp(try W03.decode($0.2)) }),
            "token outputs")
        // Only the keyword carries a keyword spelling.
        let spelled = lexed.tokens.enumerated().filter { $0.element.keywordSpelling != nil }
        #expect(spelled.map(\.offset) == [3])
        #expect(spelled.first?.element.keywordSpelling == "let")
    }

    @Test func markersAtTheStartBetweenAndAfterTokensAreAllRemoved() throws {
        let input = "⟨RLM⟩⟨RLI⟩⟨LRI⟩⟨PDI⟩לאז⟨PDI⟩ ⟨RLI⟩א⟨PDI⟩"
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)
        expectScalars(lexed.output, "let א", "lexed.output")
        w03CheckInvariants(lexed, input: decoded, "markers everywhere")
        #expect(lexed.tokens.filter { $0.kind == .marker }.count == 7)
    }

    @Test func everyMarkerKindIsRemovedBetweenTwoTokens() throws {
        for name in ["RLM", "LRI", "RLI", "FSI", "PDI"] {
            let decoded = try W03.decode("⟨\(name)⟩לאז⟨\(name)⟩ א⟨\(name)⟩")
            let lexed = try W03.lexDecoded(decoded)
            expectScalars(lexed.output, "let א", "output with \(name)")
            #expect(lexed.tokens.filter { $0.kind == .marker }.count == 3, "markers of kind \(name)")
        }
    }

    /// Plan 3.1, last paragraph: every corpus fixture has markers on every non-empty line, and the
    /// lexer removes them all.
    @Test(arguments: W03.corpusNames)
    func everyCorpusLineHasMarkersAndTheOutputHasNone(name: String) throws {
        let decoded = try W03.fixture("corpus/\(name).gikh")
        let lines = try W03.splitLines(decoded, file: "\(name).gikh")
        for (index, line) in lines.enumerated() where !line.isEmpty {
            #expect(
                line.unicodeScalars.contains { BidiMarker.isMarker($0) },
                "\(name).gikh line \(index + 1) has no marker")
        }
        let lexed = try W03.lexDecoded(decoded)
        #expect(
            !lexed.output.unicodeScalars.contains { BidiMarker.isMarker($0) },
            "\(name): a marker is left in the parse text")
        let markerTokens = lexed.tokens.filter { $0.kind == .marker }.count
        let markerScalars = decoded.unicodeScalars.filter { BidiMarker.isMarker($0) }.count
        #expect(markerTokens == markerScalars, "\(name): every marker scalar is a marker token")
    }

    // MARK: 3.2 Inside a token: errors

    static let insideCases: [W03ErrorCase] = {
        let markers: [(String, Unicode.Scalar)] = [
            ("RLM", "\u{200F}"), ("LRI", "\u{2066}"), ("RLI", "\u{2067}"), ("FSI", "\u{2068}"), ("PDI", "\u{2069}"),
        ]
        var cases = markers.map { name, scalar in
            W03ErrorCase(
                name: "inside a name, \(name)",
                input: "לאז דאט⟨\(name)⟩ן = 1",
                expected: .markerInsideToken(marker: scalar, position: pos(7, 13, 1, 8)))
        }
        cases += [
            W03ErrorCase(
                name: "inside a keyword word",
                input: "לא⟨RLM⟩ז א = 1",
                expected: .markerInsideToken(marker: "\u{200F}", position: pos(2, 4, 1, 3))),
            W03ErrorCase(
                name: "between two names that would join",
                input: "לאז א = ב⟨LRI⟩Foo⟨PDI⟩",
                expected: .markerInsideToken(marker: "\u{2066}", position: pos(9, 14, 1, 10))),
            W03ErrorCase(
                name: "inside a number",
                input: "לאז א = 1⟨RLM⟩2",
                expected: .markerInsideToken(marker: "\u{200F}", position: pos(9, 13, 1, 10))),
            W03ErrorCase(
                name: "inside an operator",
                input: "לאז א = ב =⟨PDI⟩= ג",
                expected: .markerInsideToken(marker: "\u{2069}", position: pos(11, 16, 1, 12))),
            W03ErrorCase(
                name: "between # and a keyword word",
                input: "#⟨LRI⟩אויב טעסט",
                expected: .markerInsideToken(marker: "\u{2066}", position: pos(1, 1, 1, 2))),
            W03ErrorCase(
                name: "inside a string opening",
                input: "לאז א = #⟨FSI⟩\"ב\"#",
                expected: .markerInsideToken(marker: "\u{2068}", position: pos(9, 13, 1, 10))),
            W03ErrorCase(
                name: "inside a comment opener",
                input: "לאז א = 1 /⟨RLM⟩/ הערה",
                expected: .markerInsideToken(marker: "\u{200F}", position: pos(11, 15, 1, 12))),
        ]
        return cases
    }()

    @Test(arguments: W03_2_Markers.insideCases)
    func aMarkerThatWouldJoinTwoScalarsIntoOneTokenIsAnError(testCase: W03ErrorCase) {
        expectModeBError(testCase.expected) { try W03.lex(testCase.input) }
    }

    @Test func parsingReportsTheSameMarkerError() throws {
        let input = try W03.decode("לאז דאט⟨RLM⟩ן = 1")
        let table = try W03.table()
        expectModeBError(.markerInsideToken(marker: "\u{200F}", position: pos(7, 13, 1, 8))) {
            try ModeBParser.parse(input, keywords: table)
        }
    }

    @Test func theFirstErrorInTextOrderIsThrown() {
        // The marker inside the name comes before the one inside the number.
        expectModeBError(.markerInsideToken(marker: "\u{200F}", position: pos(7, 13, 1, 8))) {
            try W03.lex("לאז דאט⟨RLM⟩ן = 1⟨PDI⟩2")
        }
    }

    // MARK: 3.3 Inside string text and comments: kept

    @Test func aMarkerInsideStringTextStaysInTheOutput() throws {
        let input = "לאז א = ⟨FSI⟩\"א⟨RLM⟩ב\"⟨PDI⟩"
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)
        expectScalars(lexed.output, try W03.decode("let א = \"א⟨RLM⟩ב\""), "lexed.output")
        w03CheckInvariants(lexed, input: decoded, "marker in string text")
        // The marker in the text is part of the stringText token, not a marker token.
        #expect(lexed.tokens.filter { $0.kind == .marker }.count == 2)
        let text = lexed.tokens.filter { $0.kind == .stringText }
        #expect(text.count == 1)
        if let token = text.first { expectScalars(token.text, try W03.decode("א⟨RLM⟩ב"), "stringText") }
    }

    @Test func markersInsideALineCommentStayInTheOutput() throws {
        let input = "לאז א = 1 // הערה⟨RLM⟩ ⟨LRI⟩x⟨PDI⟩"
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)
        expectScalars(lexed.output, try W03.decode("let א = 1 // הערה⟨RLM⟩ ⟨LRI⟩x⟨PDI⟩"), "lexed.output")
        w03CheckInvariants(lexed, input: decoded, "markers in a comment")
        #expect(lexed.tokens.filter { $0.kind == .marker }.isEmpty)
        #expect(lexed.tokens.filter { $0.kind == .lineComment }.count == 1)
    }

    @Test func markersInsideABlockCommentStayInTheOutput() throws {
        let input = "לאז א = 1 /* ⟨RLM⟩ב⟨PDI⟩ */"
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)
        expectScalars(lexed.output, try W03.decode("let א = 1 /* ⟨RLM⟩ב⟨PDI⟩ */"), "lexed.output")
        #expect(lexed.tokens.filter { $0.kind == .marker }.isEmpty)
        #expect(lexed.tokens.filter { $0.kind == .blockComment }.count == 1)
    }

    @Test func aMarkerInsideAStringsClosingDelimiterIsTextSoTheStringDoesNotClose() throws {
        // ML 4.1: `#"…"⟨RLM⟩#` — the marker is text, so there is no closing `"#`.
        let decoded = try W03.decode("לאז א = #\"ב\"⟨RLM⟩#")
        expectModeBError(.unterminatedString(start: pos(8, 12, 1, 9))) { try W03.lexDecoded(decoded) }
    }

    // MARK: 3.4 Other invisible characters (task 0026's default)

    static let invisibleCases: [W03ErrorCase] = [
        W03ErrorCase(
            name: "ZWSP after a name",
            input: "לאז א⟨U+200B⟩ = 1",
            expected: .forbiddenCharacter(scalar: "\u{200B}", position: pos(5, 9, 1, 6))),
        W03ErrorCase(
            name: "LRM is not one of the five",
            input: "לאז א = 1⟨U+200E⟩",
            expected: .forbiddenCharacter(scalar: "\u{200E}", position: pos(9, 13, 1, 10))),
        W03ErrorCase(
            name: "ALM after a keyword",
            input: "לאז⟨U+061C⟩ א = 1",
            expected: .forbiddenCharacter(scalar: "\u{061C}", position: pos(3, 6, 1, 4))),
        W03ErrorCase(
            name: "soft hyphen inside a name",
            input: "לאז א⟨U+00AD⟩ב = 1",
            expected: .forbiddenCharacter(scalar: "\u{00AD}", position: pos(5, 9, 1, 6))),
        W03ErrorCase(
            name: "BOM at offset 0",
            input: "⟨U+FEFF⟩לאז א = 1",
            expected: .forbiddenCharacter(scalar: "\u{FEFF}", position: pos(0, 0, 1, 1))),
        W03ErrorCase(
            name: "no-break space",
            input: "לאז⟨U+00A0⟩א = 1",
            expected: .unexpectedCharacter(scalar: "\u{00A0}", position: pos(3, 6, 1, 4))),
        W03ErrorCase(
            name: "apostrophe",
            input: "לאז א = 'ב'",
            expected: .unexpectedCharacter(scalar: "'", position: pos(8, 12, 1, 9))),
    ]

    @Test(arguments: W03_2_Markers.invisibleCases)
    func otherInvisibleAndUnknownScalarsInCodeAreErrors(testCase: W03ErrorCase) {
        expectModeBError(testCase.expected) { try W03.lex(testCase.input) }
    }

    @Test func invisibleCharactersInsideStringTextAreKept() throws {
        let input = "לאז א = \"⟨U+200B⟩⟨U+061C⟩\""
        let decoded = try W03.decode(input)
        let lexed = try W03.lexDecoded(decoded)
        expectScalars(lexed.output, try W03.decode("let א = \"⟨U+200B⟩⟨U+061C⟩\""), "lexed.output")
        w03CheckInvariants(lexed, input: decoded, "invisible characters in string text")
    }
}
