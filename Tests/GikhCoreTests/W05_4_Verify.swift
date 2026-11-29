// W05.4: `verify` fails on each problem and names it; it passes on fmt output.
// Plan: docs/w05-test-plan.md section 5 (1 each problem kind, 2 passes on fmt output, 3 kinds,
// 4 unreadable, 5 B→C refusal, 6 the repairing lexer). Fixtures: Tests/Fixtures/W05/verify and
// the corpora of W05.1 and W05.3. Everything goes through `V.verify(text, gikhPath:)`; problems
// are compared as (line, column, message) in order, messages and Yiddish by scalars.

import Testing
import GikhCore

@Suite struct W05_4_Verify {

    // MARK: 1 and 3. Each problem kind, with its message and its kind

    struct Expected: Sendable {
        let line: Int
        let column: Int
        let message: String
        let kind: VerifyProblem.Kind
    }

    static let vav2Ayin = "\u{05D5}\u{05D5}\u{05E2}"  // "ווע"
    static let ligatureAyin = "\u{05F0}\u{05E2}"  // "װע"

    /// Plan section 5, item 1 (messages) and item 3 (kinds), per file.
    static let expectedProblems: [String: [Expected]] = [
        "unformatted": [
            Expected(line: 1, column: 1, message: "not formatted: the file has no bidi markers", kind: .noMarkers)
        ],
        "misplaced": [
            Expected(
                line: 2, column: 1, message: "bidi markers here are \u{27E8}RLI\u{27E9}; gikh fmt writes \u{27E8}RLM\u{27E9}\u{27E8}RLI\u{27E9}",
                kind: .misplacedMarkers(found: ["\u{2067}"], expected: ["\u{200F}", "\u{2067}"])),
            Expected(
                line: 3, column: 19, message: "bidi markers here are \u{27E8}PDI\u{27E9}; gikh fmt writes none",
                kind: .misplacedMarkers(found: ["\u{2069}"], expected: [])),
            Expected(
                line: 5, column: 17, message: "bidi markers here are \u{27E8}LRI\u{27E9}; gikh fmt writes none",
                kind: .misplacedMarkers(found: ["\u{2066}"], expected: [])),
        ],
        "inside-token": [
            Expected(line: 3, column: 16, message: "bidi marker LRI inside a token", kind: .markerInsideToken("\u{2066}"))
        ],
        "variant": [
            Expected(
                line: 1, column: 15,
                message: "non-official spelling \"\(ligatureAyin)\u{05E8}\u{05D8}\"; the official spelling is \"\(vav2Ayin)\u{05E8}\u{05D8}\"",
                kind: .spellingVariant(variant: "\(ligatureAyin)\u{05E8}\u{05D8}", official: "\(vav2Ayin)\u{05E8}\u{05D8}")),
            Expected(
                line: 2, column: 3,
                message: "\"\(ligatureAyin)\u{05E7}\u{05E1}\u{05DC}\" is a spelling variant of the keyword \"\(vav2Ayin)\u{05E7}\u{05E1}\u{05DC}\" (switch); write it as \"\(vav2Ayin)\u{05E7}\u{05E1}\u{05DC}\" if the keyword is meant, or in backticks if it is a name",
                kind: .spellingVariant(
                    variant: "\(ligatureAyin)\u{05E7}\u{05E1}\u{05DC}", official: "\(vav2Ayin)\u{05E7}\u{05E1}\u{05DC}")),
        ],
        "presentation-form": [
            Expected(
                line: 1, column: 7,
                message: "presentation-form letter U+FB2E in a name; the stored form is U+05D0 U+05B7",
                kind: .presentationForm(scalar: "\u{FB2E}", storedForm: ["\u{05D0}", "\u{05B7}"])),
            Expected(line: 2, column: 7, message: "marks on a letter not in canonical order", kind: .markOrder),
        ],
        "latin-keyword": [
            Expected(
                line: 1, column: 4,
                message: "B\u{2192}C\u{2192}B changes \"func\" to \"\u{05E4}\u{05D5}\u{05E0}\u{05E7}\u{05E6}\u{05D9}\u{05E2}\"",
                kind: .roundTripChanges(from: "func", to: "\u{05E4}\u{05D5}\u{05E0}\u{05E7}\u{05E6}\u{05D9}\u{05E2}")),
        ],
    ]

    static let verifyNames = ["unformatted", "misplaced", "inside-token", "variant", "presentation-form", "latin-keyword"]

    @Test func theExpectedMessagesAreThePlansWords() {
        // The escaped strings above, against the plan's text.
        #expect(scalars(Self.expectedProblems["variant"]![0].message) == scalars("non-official spelling \"װערט\"; the official spelling is \"ווערט\""))
        #expect(scalars(Self.expectedProblems["variant"]![1].message) == scalars("\"װעקסל\" is a spelling variant of the keyword \"וועקסל\" (switch); write it as \"וועקסל\" if the keyword is meant, or in backticks if it is a name"))
        #expect(scalars(Self.expectedProblems["latin-keyword"]![0].message) == scalars("B→C→B changes \"func\" to \"פונקציע\""))
        #expect(scalars(Self.expectedProblems["misplaced"]![0].message) == scalars("bidi markers here are ⟨RLI⟩; gikh fmt writes ⟨RLM⟩⟨RLI⟩"))
    }

    @Test(arguments: Self.verifyNames)
    func eachFileHasExactlyItsProblemsWithTheirMessages(name: String) throws {
        let text = try W05.fixture("verify/\(name).gikh")
        let problems = try W05.verifier().verify(text, gikhPath: "\(name).gikh")
        let expected = Self.expectedProblems[name] ?? []
        #expect(
            problems.map { fpLine($0) } == expected.map { fpLine($0.line, $0.column, $0.message) },
            "\(name): problems")
    }

    @Test(arguments: Self.verifyNames)
    func eachProblemHasItsKind(name: String) throws {
        let text = try W05.fixture("verify/\(name).gikh")
        let problems = try W05.verifier().verify(text, gikhPath: "\(name).gikh")
        let expected = Self.expectedProblems[name] ?? []
        #expect(problems.map { fp($0.kind) } == expected.map { fp($0.kind) }, "\(name): kinds")
    }

    // MARK: 2. Passes on fmt output

    @Test(arguments: W05.expectedFiles)
    func verifyPassesOnEveryTextOfTheRoundTripCorpus(file: String) throws {
        let y = try W05.fixture(file)
        let problems = try W05.verifier().verify(y, gikhPath: W05.gikhPath(file))
        #expect(problems.isEmpty, "\(file): \(problems.map { fpLine($0) })")
    }

    @Test(arguments: W05.idempotenceCorpus)
    func verifyPassesOnFmtOfEveryInputOfTheIdempotenceCorpus(path: String) throws {
        let formatted = try W05.fmt(try W05.decoded(path))
        let problems = try W05.verifier().verify(formatted, gikhPath: W05.gikhPath(path))
        #expect(problems.isEmpty, "fmt(\(path)): \(problems.map { fpLine($0) })")
    }

    // MARK: 4. Unreadable

    @Test func anUnreadableFileIsOneProblem() throws {
        let problems = try W05.verifier().verify("\u{05DC}\u{05D0}\u{05D6} \u{05D0} = \"\u{05D1}\n", gikhPath: "u.gikh")
        #expect(problems.map { fpLine($0) } == [fpLine(1, 9, "cannot be read: unterminated string literal")])
        #expect(problems.map { fp($0.kind) } == [fp(VerifyProblem.Kind.unreadable(.unterminatedString(start: pos(8, 12, 1, 9))))])
    }

    // MARK: 5. B→C refusal

    @Test func aSourceLocationDirectiveIsOneProblem() throws {
        let text = "\u{200F}\u{2067}#\u{05E7}\u{05D5}\u{05D5}\u{05D0}\u{05DC}\u{05BE}\u{05D0}\u{05E8}\u{05D8}()\u{2069}\n"
        #expect(scalars(text) == scalars(try W05.decode("⟨RLM⟩⟨RLI⟩#קוואל־ארט()⟨PDI⟩\n")))
        let problems = try W05.verifier().verify(text, gikhPath: "s.gikh")
        #expect(
            problems.map { fpLine($0) }
                == [fpLine(1, 3, "B\u{2192}C fails: #sourceLocation is not allowed in a .gikh file")])
    }

    // MARK: 6. The repairing lexer

    @Test func theRepairingLexerRemovesAndRecordsMarkersInsideTokens() throws {
        let input = try W05.decode("לא⟨RLM⟩ז א⟨LRI⟩ב = 1\n")
        let repaired = try ModeBLexer(keywords: try W05.keywords()).lexRemovingMarkersInsideTokens(input)
        #expect(
            repaired.removed.map { "\(fp($0.marker)) at \(fp($0.position))" }
                == ["\(fp("\u{200F}" as Unicode.Scalar)) at \(fp(pos(2, 4, 1, 3)))",
                    "\(fp("\u{2066}" as Unicode.Scalar)) at \(fp(pos(6, 12, 1, 7)))"])
        expectScalars(repaired.lexed.source, "\u{05DC}\u{05D0}\u{05D6} \u{05D0}\u{05D1} = 1\n", "lexed.source")
        guard let first = repaired.lexed.tokens.first else {
            Issue.record("no tokens")
            return
        }
        #expect(first.kind == .word)
        expectScalars(first.text, "\u{05DC}\u{05D0}\u{05D6}", "first token")
        #expect(first.keywordSpelling.map { scalars($0) } == scalars("let"))

        guard let ab = repaired.lexed.tokens.first(where: { scalars($0.text) == [0x05D0, 0x05D1] }) else {
            Issue.record("no word אב")
            return
        }
        #expect(fp(ab.range.start) == fp(pos(4, 7, 1, 5)), "position of אב in lexed.source")
        let mapped = repaired.inputPosition(of: ab.range.start)
        #expect(mapped.offset == 5)
        #expect(mapped.line == 1)
        #expect(mapped.column == 6)
        #expect(fp(mapped) == fp(pos(5, 10, 1, 6)))
    }

    @Test func withoutMarkersInsideTokensTheRepairingLexerIsTheLexer() throws {
        let input = try W05.fixture("fmt/code.expected")
        let lexer = ModeBLexer(keywords: try W05.keywords())
        let repaired = try lexer.lexRemovingMarkersInsideTokens(input)
        let plain = try lexer.lex(input)
        #expect(repaired.removed.isEmpty)
        #expect(repaired.lexed.tokens.map { fp($0) } == plain.tokens.map { fp($0) })
        expectBytes(repaired.lexed.source, input, "lexed.source")
    }

    @Test func anotherLexerErrorIsThrownWithItsInputPosition() throws {
        let input = try W05.decode("א⟨RLM⟩ב \"\n")
        let lexer = ModeBLexer(keywords: try W05.keywords())
        expectModeBError(.unterminatedString(start: pos(4, 8, 1, 5))) {
            try lexer.lexRemovingMarkersInsideTokens(input)
        }
    }
}
