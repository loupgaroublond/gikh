// W03.3: each case in its own fixture: division, key paths and the interpolation backslash flip;
// slashes inside string text, comments and regex literals are unchanged.
// Plan: docs/w03-test-plan.md section 4. Fixtures: Tests/Fixtures/W03/slashes.
//
// Not here, by decision of the orchestrator: bare `/.../` regex literals (ML 5.2, R1 vs R2) and
// everything that depends on how a literal `/(` in string text is written (ML 5.3, S0 vs S1).

import Testing
import GikhCore

@Suite struct W03_3_Slashes {

    @Test(arguments: W03.slashNames)
    func theLexerOutputIsTheExpectedText(name: String) throws {
        let input = try W03.fixture("slashes/\(name).gikh")
        let expected = try W03.fixture("slashes/\(name).expected")
        let lexed = try W03.lexDecoded(input)
        expectScalars(lexed.output, expected, "\(name): lexed.output")
    }

    @Test(arguments: W03.slashNames)
    func theExpectedTextParsesWithoutErrors(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("slashes/\(name).gikh"))
        #expect(
            parsed.diagnostics.isEmpty,
            "\(name): \(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
    }

    @Test(arguments: W03.slashNames)
    func theSlashFlipRoundTripsExactly(name: String) throws {
        let input = try W03.fixture("slashes/\(name).gikh")
        let modeC = try SlashFlip.toModeC(input)
        let back = try SlashFlip.toModeB(modeC)
        expectScalars(back, input, "\(name): toModeB(toModeC(x))")
    }

    // MARK: What each fixture shows, asserted on tokens

    @Test func divisionIsABackslashOperatorInModeB() throws {
        let lexed = try W03.lexDecoded(try W03.fixture("slashes/division.gikh"))
        let operators = lexed.tokens.filter { $0.kind == .operator }
        // `=`, `\`, `=`, `\`, `\=`, `=`, `\`, `\`, `\` ; every `\` or `\=` comes out with `/`.
        for token in operators where token.text.unicodeScalars.contains(where: { $0.value == 0x5C }) {
            expectScalars(
                token.output, String(String.UnicodeScalarView(token.text.unicodeScalars.map { $0.value == 0x5C ? "/" : $0 })),
                "output of \(fp(token))")
        }
        #expect(operators.contains { scalars($0.text) == [0x5C, 0x3D] && scalars($0.output) == [0x2F, 0x3D] })
        #expect(lexed.tokens.filter { $0.kind == .keyPathSlash }.isEmpty)
    }

    @Test func aSlashThatIsNotACommentIsAKeyPathSlashWithBackslashOutput() throws {
        let lexed = try W03.lexDecoded(try W03.fixture("slashes/keypath.gikh"))
        let slashes = lexed.tokens.filter { $0.kind == .keyPathSlash }
        #expect(slashes.count == 5)
        for token in slashes {
            expectScalars(token.text, "/", "keyPathSlash text")
            expectScalars(token.output, "\\", "keyPathSlash output")
            #expect(token.keywordSpelling == nil)
        }
        #expect(lexed.tokens.filter { $0.kind == .operator }.count == 5)  // the five `=`
    }

    @Test func interpolationOpenAndCloseInTheSlashFixture() throws {
        let lexed = try W03.lexDecoded(try W03.fixture("slashes/interpolation.gikh"))
        let opens = lexed.tokens.filter { $0.kind == .interpolationOpen }
        #expect(opens.count == 4)
        for token in opens {
            expectScalars(token.text, "/(", "interpolationOpen text")
            expectScalars(token.output, "\\(", "interpolationOpen output")
        }
        #expect(lexed.tokens.filter { $0.kind == .interpolationClose }.count == 4)
        // The division inside the last interpolation is flipped.
        #expect(lexed.tokens.contains { $0.kind == .operator && scalars($0.text) == [0x5C] && scalars($0.output) == [0x2F] })
    }

    @Test func stringTextIsNotTouched() throws {
        let lexed = try W03.lexDecoded(try W03.fixture("slashes/string-text.gikh"))
        #expect(lexed.tokens.filter { $0.kind == .keyPathSlash || $0.kind == .interpolationOpen }.isEmpty)
        #expect(lexed.tokens.filter { $0.kind == .lineComment || $0.kind == .blockComment }.isEmpty)
        let texts = lexed.tokens.filter { $0.kind == .stringText }
        #expect(texts.count == 4)
        for token in texts { expectScalars(token.output, token.text, "stringText output") }
    }

    @Test func commentsAreCommentsAndTheCodeBackslashBetweenThemIsFlipped() throws {
        let lexed = try W03.lexDecoded(try W03.fixture("slashes/comments.gikh"))
        #expect(lexed.tokens.filter { $0.kind == .lineComment }.count == 1)
        let blocks = lexed.tokens.filter { $0.kind == .blockComment }
        #expect(blocks.count == 2)
        for token in lexed.tokens where token.kind == .lineComment || token.kind == .blockComment {
            expectScalars(token.output, token.text, "comment output")
        }
        // The nested block comment is one token.
        #expect(blocks.contains { scalars($0.text) == scalars("/* /* אינעווייניק / */ \\ */") })
        // The only code slash is the `\` on line 2.
        let code = lexed.tokens.filter { $0.kind == .operator && $0.text.unicodeScalars.contains { $0.value == 0x5C } }
        #expect(code.count == 1)
        if let token = code.first {
            expectScalars(token.output, "/", "code backslash")
            #expect(token.range.start.line == 2)
        }
    }

    @Test func extendedRegexLiteralsAreOneTokenEachAndUnchanged() throws {
        let input = try W03.fixture("slashes/regex.gikh")
        let lexed = try W03.lexDecoded(input)
        let regexes = lexed.tokens.filter { $0.kind == .regex }
        #expect(regexes.count == 4)
        for token in regexes { expectScalars(token.output, token.text, "regex output") }
        let wanted = [
            "#/\\d+/\\w*/#",
            "#/[a-z]+\\/x/#",
            "##/a/#b/##",
            "#/\n  a/b \\ c\n  /#",
        ]
        #expect(regexes.map { fp($0.text) } == wanted.map { fp($0) })
        #expect(lexed.tokens.filter { $0.kind == .keyPathSlash }.isEmpty)
    }

    // MARK: Errors

    static let slashErrors: [W03ErrorCase] = [
        W03ErrorCase(
            name: "\\\\ would become //",
            input: #"לאז א = ב \\ ג"#,
            expected: .slashFormsComment(position: pos(10, 15, 1, 11))),
        W03ErrorCase(
            name: "\\// would become ///",
            input: #"לאז א = ב \// הערה"#,
            expected: .slashFormsComment(position: pos(10, 15, 1, 11))),
        W03ErrorCase(
            name: "*\\ would become */",
            input: #"לאז א = ב *\ ג"#,
            expected: .slashFormsComment(position: pos(10, 15, 1, 11))),
        W03ErrorCase(
            name: "unterminated block comment",
            input: "לאז א = 1 /* /* */",
            expected: .unterminatedBlockComment(start: pos(10, 14, 1, 11))),
        W03ErrorCase(
            name: "unterminated regex",
            input: "לאז א = #/ab",
            expected: .unterminatedRegex(start: pos(8, 12, 1, 9))),
        W03ErrorCase(
            name: "unterminated backtick",
            input: "לאז `א = 1",
            expected: .unterminatedBacktick(start: pos(4, 7, 1, 5))),
    ]

    @Test(arguments: W03_3_Slashes.slashErrors)
    func theLexerThrowsTheSpecifiedError(testCase: W03ErrorCase) {
        expectModeBError(testCase.expected) { try W03.lex(testCase.input) }
    }

    /// ML 5.4: `SlashFlip.toModeC` throws the slash errors and the unterminated block comment and
    /// regex errors too. (Beyond the plan's table, which lists the lexer only. The backtick case is
    /// left out: whether the flip tracks backticks is not specified.)
    @Test(arguments: W03_3_Slashes.slashErrors.dropLast())
    func theSlashFlipThrowsTheSameError(testCase: W03ErrorCase) throws {
        let input = try W03.decode(testCase.input)
        expectModeBError(testCase.expected) { try SlashFlip.toModeC(input) }
    }

    @Test func toModeBRejectsABackslashRightBeforeASlashOrAStar() {
        expectModeBError(.slashFormsComment(position: pos(2, 3, 1, 3))) {
            try SlashFlip.toModeB("\u{05D0} \\/ \u{05D1}")
        }
        expectModeBError(.slashFormsComment(position: pos(2, 3, 1, 3))) {
            try SlashFlip.toModeB("\u{05D0} \\* \u{05D1}")
        }
    }
}
