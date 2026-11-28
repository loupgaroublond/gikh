// W03.4: every string-literal form round-trips exactly: single-line, multi-line, raw, and with
// nested interpolation.
// Plan: docs/w03-test-plan.md section 5. Fixtures: Tests/Fixtures/W03/strings (one literal each,
// no keywords, so the lexer's output and `SlashFlip.toModeC` agree).
//
// Not here, by decision of the orchestrator: the cases that depend on how a literal `/(` in string
// text is written (ML 5.3, S0 vs S1): the `backslashInterpolation` and `unrepresentableSlashParen`
// errors of the plan's table.

import Testing
import GikhCore

@Suite struct W03_4_Strings {

    @Test(arguments: W03.stringNames)
    func theLexerOutputIsTheExpectedText(name: String) throws {
        let input = try W03.fixture("strings/\(name).gikh")
        let expected = try W03.fixture("strings/\(name).expected")
        let lexed = try W03.lexDecoded(input)
        expectScalars(lexed.output, expected, "\(name): lexed.output")
    }

    @Test(arguments: W03.stringNames)
    func theSlashFlipToModeCGivesTheExpectedText(name: String) throws {
        let input = try W03.fixture("strings/\(name).gikh")
        let expected = try W03.fixture("strings/\(name).expected")
        expectScalars(try SlashFlip.toModeC(input), expected, "\(name): toModeC")
    }

    @Test(arguments: W03.stringNames)
    func theSlashFlipToModeBGivesTheOriginalBack(name: String) throws {
        let input = try W03.fixture("strings/\(name).gikh")
        let expected = try W03.fixture("strings/\(name).expected")
        expectScalars(try SlashFlip.toModeB(expected), input, "\(name): toModeB")
    }

    @Test(arguments: W03.stringNames)
    func theLiteralParsesWithoutErrors(name: String) throws {
        let parsed = try W03.parseDecoded(try W03.fixture("strings/\(name).gikh"))
        #expect(
            parsed.diagnostics.isEmpty,
            "\(name): \(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
    }

    // MARK: Token kinds

    private func expectTokens(
        _ lexed: LexedModeB, _ wanted: [(ModeBTokenKind, String, String)], _ label: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        #expect(lexed.tokens.map(\.kind) == wanted.map(\.0), "\(label): kinds", sourceLocation: sourceLocation)
        #expect(
            lexed.tokens.map { fp($0.text) } == (try wanted.map { fp(try W03.decode($0.1)) }),
            "\(label): texts", sourceLocation: sourceLocation)
        #expect(
            lexed.tokens.map { fp($0.output) } == (try wanted.map { fp(try W03.decode($0.2)) }),
            "\(label): outputs", sourceLocation: sourceLocation)
    }

    @Test func nestedInterpolationHasTheSpecifiedTokens() throws {
        let input = try W03.fixture("strings/nested-interpolation.gikh")
        let lexed = try W03.lexDecoded(input)
        try expectTokens(
            lexed,
            [
                (.stringOpen, "\"", "\""),
                (.stringText, "א ", "א "),
                (.interpolationOpen, "/(", "\\("),
                (.word, "ב", "ב"),
                (.whitespace, " ", " "),
                (.operator, "+", "+"),
                (.whitespace, " ", " "),
                (.stringOpen, "\"", "\""),
                (.stringText, "ג ", "ג "),
                (.interpolationOpen, "/(", "\\("),
                (.word, "ד", "ד"),
                (.interpolationClose, ")", ")"),
                (.stringText, " ה", " ה"),
                (.stringClose, "\"", "\""),
                (.interpolationClose, ")", ")"),
                (.stringText, " ו", " ו"),
                (.stringClose, "\"", "\""),
                (.newline, "\n", "\n"),
            ], "nested-interpolation")
        w03CheckInvariants(lexed, input: input, "nested-interpolation")
    }

    @Test func aRawStringHasTheSpecifiedTokens() throws {
        let input = try W03.fixture("strings/raw.gikh")
        let lexed = try W03.lexDecoded(input)
        try expectTokens(
            lexed,
            [
                (.stringOpen, "#\"", "#\""),
                (.stringText, "רוי \\(ניט) ", "רוי \\(ניט) "),
                (.interpolationOpen, "/#(", "\\#("),
                (.word, "יא", "יא"),
                (.interpolationClose, ")", ")"),
                (.stringText, " \"ציטאט\" \\n", " \"ציטאט\" \\n"),
                (.stringClose, "\"#", "\"#"),
                (.newline, "\n", "\n"),
            ], "raw")
        w03CheckInvariants(lexed, input: input, "raw")
    }

    // MARK: Errors

    static let stringErrors: [W03ErrorCase] = [
        W03ErrorCase(
            name: "single-line string reaches a line end",
            input: "\"ב\n",
            expected: .unterminatedString(start: pos(0, 0, 1, 1))),
        W03ErrorCase(
            name: "multi-line string reaches the end of the text",
            input: "\"\"\"\nב\n",
            expected: .unterminatedString(start: pos(0, 0, 1, 1))),
    ]

    @Test(arguments: W03_4_Strings.stringErrors)
    func anUnterminatedStringIsAnError(testCase: W03ErrorCase) {
        expectModeBError(testCase.expected) { try W03.lex(testCase.input) }
    }
}
