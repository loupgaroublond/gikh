// W05.2: marker placement follows the rule for each line kind; no marker inside a name, string
// text or comment.
// Plan: docs/w05-test-plan.md section 3 (1 goldens, 2 never inside a name/string text/comment,
// 3 the rule line by line, 4 edge inputs, 5 rejected input, 6 messages). Fixtures:
// Tests/Fixtures/W05/fmt and showcase. Every output is compared byte for byte; nothing is removed
// from either side before comparing.

import Testing
import GikhCore

@Suite struct W05_2_Markers {

    // MARK: 1. Goldens

    @Test(arguments: W05.fmtNames)
    func fmtOfTheInputIsTheExpectedFileByteForByte(name: String) throws {
        let x = try W05.fixture("fmt/\(name).gikh")
        let y = try W05.fixture("fmt/\(name).expected")
        expectBytes(try W05.fmt(x), y, "fmt/\(name)")
    }

    // MARK: 2. Never inside a name, string text or comment

    static let textKinds: [(ModeBTokenKind, String)] = [
        (.stringText, "stringText"), (.lineComment, "lineComment"), (.blockComment, "blockComment"),
        (.regex, "regex"),
    ]

    /// For each kind of `textKinds`, the number of marker scalars inside tokens of that kind.
    static func markersInText(_ lexed: LexedModeB) -> [Int] {
        textKinds.map { kind, _ in
            lexed.tokens.filter { $0.kind == kind }.reduce(0) { $0 + W05.markerCount($1.text) }
        }
    }

    @Test(arguments: W05.fmtNames)
    func fmtAddsNoMarkerInsideStringTextCommentsOrRegexAndNoneInAWord(name: String) throws {
        let lexer = try W05.emptyLexer()
        let input = try lexer.lex(try W05.fixture("fmt/\(name).gikh"))
        let output = try lexer.lex(try W05.fixture("fmt/\(name).expected"))
        let before = Self.markersInText(input)
        let after = Self.markersInText(output)
        for (index, (_, kindName)) in Self.textKinds.enumerated() {
            #expect(before[index] == after[index], "\(name): markers inside \(kindName): input \(before[index]), output \(after[index])")
        }
        if name == "markers-in-text" {
            #expect(before == [3, 2, 1, 0], "markers-in-text input: \(before)")
            #expect(after == [3, 2, 1, 0], "markers-in-text output: \(after)")
        }
        for token in output.tokens where token.kind == .word {
            #expect(W05.markerCount(token.text) == 0, "\(name): word with a marker: \(fp(token))")
        }
    }

    // MARK: 3. The rule, checked line by line

    /// Every place where the lexed fmt output breaks the rule of plan section 3, item 3.
    static func ruleViolations(_ tokens: [ModeBToken]) -> [String] {
        var problems: [String] = []
        var depth = 0
        var lineStarts = true
        func describe(_ k: Int) -> String { k < tokens.count ? "token \(k) \(fp(tokens[k]))" : "end of text" }
        for k in tokens.indices {
            let token = tokens[k]
            let previous = k > 0 ? tokens[k - 1] : nil
            let next = k + 1 < tokens.count ? tokens[k + 1] : nil
            if lineStarts {
                lineStarts = false
                if !W05.isMarkerToken(token, "\u{200F}") {
                    problems.append("a line does not begin with RLM: \(describe(k))")
                } else {
                    var n = k + 1
                    if n < tokens.count, tokens[n].kind == .whitespace { n += 1 }
                    if n < tokens.count, tokens[n].kind != .newline, !W05.isMarkerToken(tokens[n], "\u{2067}") {
                        problems.append("no RLI after RLM and indentation: \(describe(n))")
                    }
                }
            }
            switch token.kind {
            case .stringOpen:
                if !W05.isMarkerToken(previous, "\u{2068}") { problems.append("stringOpen not after FSI: \(describe(k))") }
                depth += 1
            case .stringClose:
                if !W05.isMarkerToken(next, "\u{2069}") { problems.append("stringClose not before PDI: \(describe(k))") }
                depth -= 1
            case .newline:
                if depth == 0, next != nil { lineStarts = true }
            case .word where W05.isLeftToRightWord(token), .regex:
                let directlyAfterLRI = W05.isMarkerToken(previous, "\u{2066}")
                let afterPoundOrAt =
                    token.kind == .word && k >= 2 && previous?.kind == .punctuation
                    && (scalars(previous?.text ?? "") == [0x23] || scalars(previous?.text ?? "") == [0x40])
                    && W05.isMarkerToken(tokens[k - 2], "\u{2066}")
                if !(directlyAfterLRI || afterPoundOrAt) {
                    problems.append("left-to-right word or regex not after LRI: \(describe(k))")
                }
                if !W05.isMarkerToken(next, "\u{2069}") {
                    problems.append("left-to-right word or regex not before PDI: \(describe(k))")
                }
            case .marker where W05.isMarkerToken(token, "\u{2066}"):
                let ok: Bool
                if let next, (next.kind == .word && W05.isLeftToRightWord(next)) || next.kind == .regex {
                    ok = true
                } else if let next, next.kind == .punctuation, scalars(next.text) == [0x23] || scalars(next.text) == [0x40],
                    k + 2 < tokens.count, W05.isLeftToRightWord(tokens[k + 2])
                {
                    ok = true
                } else {
                    ok = false
                }
                if !ok { problems.append("LRI not before a left-to-right word or regex: \(describe(k + 1))") }
            default:
                break
            }
        }
        return problems
    }

    static let ruleFiles: [String] = W05.fmtNames.map { "fmt/\($0).expected" } + ["showcase/showcase.expected"]

    @Test(arguments: Self.ruleFiles)
    func everyExpectedFileFollowsTheRuleLineByLine(file: String) throws {
        let lexed = try W05.emptyLexer().lex(try W05.fixture(file))
        let problems = Self.ruleViolations(lexed.tokens)
        #expect(problems.isEmpty, "\(file):\n\(problems.joined(separator: "\n"))")
    }

    // MARK: 4. Edge inputs

    struct EdgeCase: Sendable, CustomTestStringConvertible {
        let name: String
        let input: String
        let output: String
        var testDescription: String { name }
    }

    static let edgeCases: [EdgeCase] = [
        EdgeCase(name: "empty", input: "", output: ""),
        EdgeCase(name: "one LF", input: "\n", output: "\u{200F}\n"),
        EdgeCase(
            name: "no final newline", input: "\u{05DC}\u{05D0}\u{05D6} \u{05D0} = 1",
            output: "\u{200F}\u{2067}\u{05DC}\u{05D0}\u{05D6} \u{05D0} = 1\u{2069}"),
        EdgeCase(name: "two spaces", input: "  ", output: "\u{200F}  "),
        EdgeCase(name: "comment, no newline", input: "// \u{05D0}", output: "\u{200F}\u{2067}// \u{05D0}"),
        EdgeCase(name: "CR LF then CR", input: "\r\n\r", output: "\u{200F}\r\n\u{200F}\r"),
    ]

    @Test(arguments: Self.edgeCases)
    func edgeInputs(edge: EdgeCase) throws {
        expectBytes(try W05.fmt(edge.input), edge.output, edge.name)
    }

    @Test func theEdgeInputsAreTheOnesOfThePlan() {
        // "לאז א = 1" and "// א", spelled out by scalars.
        #expect(scalars(Self.edgeCases[2].input) == scalars("לאז א = 1"))
        #expect(scalars(Self.edgeCases[4].input) == scalars("// א"))
    }

    // MARK: 5. Rejected input

    /// Task 0189 (D-0146 item 1; before it: rejected, D-0035 item 4): a marker inside a name is
    /// deleted, the result is fmt of the text without it, and the removal is listed at its place
    /// in the input. The build form (`SpellingTable.none`) rejects it as before.
    @Test func aMarkerInsideANameIsRemoved() throws {
        let input = try W05.decode("לאז איק⟨LRI⟩ס = 1\n")
        let s5 = try W05.spellings()
        let result = try ModeBFormatter.format(input, spellings: s5)
        let clean = try ModeBFormatter.format(try W05.decode("לאז איקס = 1\n"), spellings: s5)
        expectBytes(result.text, clean.text, "fmt of a name with a marker inside")
        #expect(clean.removed.isEmpty)
        #expect(result.removed == [RemovedMarker(marker: "\u{2066}", position: pos(7, 13, 1, 8))], "\(result.removed)")
        expectModeBError(.markerInsideToken(marker: "\u{2066}", position: pos(7, 13, 1, 8))) {
            try ModeBFormatter.format(input, spellings: .none)
        }
    }

    @Test func aByteOrderMarkIsRejected() throws {
        let input = try W05.decode("⟨U+FEFF⟩לאז א = 1\n")
        let s5 = try W05.spellings()
        expectModeBError(.forbiddenCharacter(scalar: "\u{FEFF}", position: pos(0, 0, 1, 1))) {
            try ModeBFormatter.format(input, spellings: s5)
        }
    }

    /// Task 0189 (D-0144 item 6; before it: rejected as `backslashInterpolation`): `\(` in a Mode B
    /// string is the literal text `/(`. fmt accepts it and changes nothing in the string; the
    /// lexer's parse text (Mode C) holds `/(`, and the whole body is one string-text token.
    @Test func aBackslashParenIsLiteralText() throws {
        let input = try W05.decode("לאז א = \"\\(ב)\"\n")
        #expect(scalars(input)[8...9] == [0x22, 0x5C])
        let s5 = try W05.spellings()
        let result = try ModeBFormatter.format(input, spellings: s5)
        let bare = String(String.UnicodeScalarView(result.text.unicodeScalars.filter { !W05.isMarker($0) }))
        expectBytes(bare, input, "fmt of a string with \\( in it, without the markers")
        let lexed = try W05.emptyLexer().lex(input)
        expectBytes(lexed.output, try W05.decode("לאז א = \"/(ב)\"\n"), "the parse text")
        let text = lexed.tokens.filter { $0.kind == .stringText }
        #expect(text.count == 1 && scalars(text.first?.text ?? "") == [0x5C, 0x28, 0x05D1, 0x29], "\(text)")
        #expect(!lexed.tokens.contains { $0.kind == .interpolationOpen })
    }

    // MARK: 6. Messages (FV §6.3)

    @Test func everyLexerErrorHasItsMessage() {
        let p = pos(0, 0, 1, 1)
        expectScalars(ModeBError.markerInsideToken(marker: "\u{2066}", position: p).message, "bidi marker LRI inside a token")
        expectScalars(ModeBError.markerInsideToken(marker: "\u{2067}", position: p).message, "bidi marker RLI inside a token")
        expectScalars(ModeBError.markerInsideToken(marker: "\u{200F}", position: p).message, "bidi marker RLM inside a token")
        expectScalars(ModeBError.markerInsideToken(marker: "\u{2068}", position: p).message, "bidi marker FSI inside a token")
        expectScalars(ModeBError.markerInsideToken(marker: "\u{2069}", position: p).message, "bidi marker PDI inside a token")
        expectScalars(ModeBError.forbiddenCharacter(scalar: "\u{FEFF}", position: p).message, "invisible character U+FEFF in code")
        expectScalars(ModeBError.forbiddenCharacter(scalar: "\u{200B}", position: p).message, "invisible character U+200B in code")
        expectScalars(ModeBError.unexpectedCharacter(scalar: "\u{00A0}", position: p).message, "unexpected character U+00A0 in code")
        expectScalars(ModeBError.unterminatedString(start: p).message, "unterminated string literal")
        expectScalars(ModeBError.unterminatedBlockComment(start: p).message, "unterminated block comment")
        expectScalars(ModeBError.unterminatedRegex(start: p).message, "unterminated regex literal")
        expectScalars(ModeBError.unterminatedBacktick(start: p).message, "unterminated backticked name")
        expectScalars(ModeBError.backslashInterpolation(position: p).message, #"\( in a string; Mode B writes interpolation as /("#)
        expectScalars(ModeBError.unrepresentableSlashParen(position: p).message, "/( in string text cannot be written in Mode B")
        expectScalars(ModeBError.slashFormsComment(position: p).message, "operator would form a comment delimiter in Mode C")
    }

    @Test func everyLexerErrorHasItsPosition() {
        let cases: [(ModeBError, TextPosition)] = [
            (.markerInsideToken(marker: "\u{2066}", position: pos(1, 2, 1, 2)), pos(1, 2, 1, 2)),
            (.forbiddenCharacter(scalar: "\u{FEFF}", position: pos(2, 3, 1, 3)), pos(2, 3, 1, 3)),
            (.unexpectedCharacter(scalar: "\u{00A0}", position: pos(3, 4, 2, 1)), pos(3, 4, 2, 1)),
            (.unterminatedString(start: pos(4, 5, 2, 2)), pos(4, 5, 2, 2)),
            (.unterminatedBlockComment(start: pos(5, 6, 2, 3)), pos(5, 6, 2, 3)),
            (.unterminatedRegex(start: pos(6, 7, 3, 1)), pos(6, 7, 3, 1)),
            (.unterminatedBacktick(start: pos(7, 8, 3, 2)), pos(7, 8, 3, 2)),
            (.backslashInterpolation(position: pos(8, 9, 3, 3)), pos(8, 9, 3, 3)),
            (.unrepresentableSlashParen(position: pos(9, 10, 4, 1)), pos(9, 10, 4, 1)),
            (.slashFormsComment(position: pos(10, 11, 4, 2)), pos(10, 11, 4, 2)),
        ]
        for (error, expected) in cases {
            #expect(fp(error.position) == fp(expected), "\(fp(error))")
        }
    }
}
