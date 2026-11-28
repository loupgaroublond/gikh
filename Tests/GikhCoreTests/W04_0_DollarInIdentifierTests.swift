// W04.0 (task 0041): `$` inside an identifier is a word-continuation character (Swift accepts
// `a$b`, `a$`, `a$1`). The lexer must report such a name whole, and must not convert the keyword
// word at its start. Leading-`$` words (`$0`, `$1`, `$name`) keep working, and `$` in string text
// and comments is untouched.
// Style as W03 (docs/w03-test-plan.md): inline inputs, Yiddish compared by scalars, invisible
// characters written `\u{...}`; the helpers are those of W03Support.swift. No fixtures are needed.
// Each expectation was checked with `swiftc -parse`: `a$b`, `self$b`, `a$`, `a-b$c` style names
// are single identifiers; `$0`, `$1` and `$p` are single dollar identifiers.

import Testing
import GikhCore

@Suite struct W04_0_DollarInIdentifier {

    private static let maqaf = "\u{05BE}"

    /// The (offset-based) range of the first occurrence of `needle` in `source`, by scalars.
    private func range(of needle: String, in source: String, occurrence: Int = 0) throws -> TextRange {
        let hay = Array(source.unicodeScalars)
        let pin = Array(needle.unicodeScalars)
        var found = 0
        var i = 0
        while i + pin.count <= hay.count {
            if Array(hay[i..<(i + pin.count)]) == pin {
                if found == occurrence {
                    let p = w03Positions(hay)
                    return TextRange(start: p[i], end: p[i + pin.count])
                }
                found += 1
            }
            i += 1
        }
        throw W03Failure("no occurrence \(occurrence) of \(fp(needle)) in the source")
    }

    // MARK: A `$` inside a name keeps the name whole

    struct NameCase: Sendable, CustomTestStringConvertible {
        let name: String
        let source: String
        /// The identifier, in full.
        let identifier: String
        var testDescription: String { name }
    }

    static let wholeNames: [NameCase] = [
        NameCase(name: "dollar between letters", source: "לאז א$ב = 1\n", identifier: "א$ב"),
        NameCase(name: "dollar between longer words", source: "לאז שפּיל$צאל = 1\n", identifier: "שפּיל$צאל"),
        NameCase(name: "trailing dollar", source: "לאז א$ = 1\n", identifier: "א$"),
        NameCase(name: "dollar then digit", source: "לאז א$1 = 1\n", identifier: "א$1"),
        NameCase(name: "two dollars", source: "לאז א$ב$ג = 1\n", identifier: "א$ב$ג"),
        NameCase(name: "maqaf then dollar", source: "לאז א\(maqaf)ב$ג = 1\n", identifier: "א\(maqaf)ב$ג"),
        NameCase(name: "dollar then maqaf", source: "לאז א$ב\(maqaf)ג = 1\n", identifier: "א$ב\(maqaf)ג"),
        NameCase(name: "trailing dollar after maqaf", source: "לאז א\(maqaf)ב$ = 1\n", identifier: "א\(maqaf)ב$"),
        NameCase(name: "latin around dollar", source: "לאז a$ב = 1\n", identifier: "a$ב"),
    ]

    @Test(arguments: wholeNames)
    func aDeclaredNameIsReportedWholeWithItsPosition(c: NameCase) throws {
        let parsed = try W03.parseDecoded(c.source)
        #expect(parsed.names.count == 1, "\(c.name): \(parsed.names.map { fp($0.text) })")
        guard let use = parsed.names.first else { return }
        expectScalars(use.text, c.identifier, "\(c.name): name text")
        #expect(use.role == .value)
        #expect(use.occurrence == .declaration)
        #expect(use.keywordSpelling == nil)
        let expected = try range(of: c.identifier, in: c.source)
        #expect(fp(use.range) == fp(expected), "\(c.name): range \(fp(use.range)), expected \(fp(expected))")
        #expect(parsed.keywords.count == 1, "\(c.name): only `לאז` is a keyword, got \(parsed.keywords.count)")
    }

    @Test(arguments: wholeNames)
    func theNameIsOneWordTokenAndNoStrayDollarToken(c: NameCase) throws {
        let lexed = try W03.lexDecoded(c.source)
        w03CheckInvariants(lexed, input: c.source, c.name)
        let words = lexed.tokens.filter { $0.kind == .word }
        #expect(words.count == 2, "\(c.name): words \(words.map { fp($0.text) })")
        if words.count == 2 {
            expectScalars(words[1].text, c.identifier, "\(c.name): word token text")
            expectScalars(words[1].output, c.identifier, "\(c.name): word token output")
            #expect(words[1].keywordSpelling == nil)
        }
        let strayDollar = lexed.tokens.filter { $0.kind == .punctuation && $0.text.unicodeScalars.elementsEqual(["$"]) }
        #expect(strayDollar.isEmpty, "\(c.name): a `$` became a token of its own")
    }

    @Test(arguments: wholeNames)
    func theConvertedTextKeepsTheNameAndParses(c: NameCase) throws {
        let parsed = try W03.parseDecoded(c.source)
        #expect(
            parsed.diagnostics.isEmpty, "\(c.name): \(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
        expectScalars(parsed.lexed.output, "let " + String(String.UnicodeScalarView(c.source.unicodeScalars.dropFirst(4))), c.name)
    }

    @Test func aUseOfTheNameIsReportedWholeToo() throws {
        let source = "לאז א$ב = 1\nלאז ג = א$ב + 1\n"
        let parsed = try W03.parseDecoded(source)
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
        let rendered = parsed.names.map { W03.render($0) }
        let expected = [
            W03.render(line: 1, role: .value, occurrence: .declaration, keyword: nil, name: "א$ב"),
            W03.render(line: 2, role: .value, occurrence: .declaration, keyword: nil, name: "ג"),
            W03.render(line: 2, role: .value, occurrence: .reference, keyword: nil, name: "א$ב"),
        ]
        #expect(rendered == expected, "names (line role occurrence keyword text) differ: \(rendered)")
        let use = parsed.names.last
        let expectedRange = try range(of: "א$ב", in: source, occurrence: 1)
        #expect(use.map { fp($0.range) } == fp(expectedRange))
    }

    // MARK: A keyword word inside a name is not converted

    @Test(arguments: [
        ("לאז זיך$ב = 1\n", "let זיך$ב = 1\n", "זיך$ב"),
        ("לאז זיך$ = 1\n", "let זיך$ = 1\n", "זיך$"),
        ("לאז זיך$1 = 1\n", "let זיך$1 = 1\n", "זיך$1"),
        ("לאז זיך$זיך = 1\n", "let זיך$זיך = 1\n", "זיך$זיך"),
        ("לאז ב$זיך = 1\n", "let ב$זיך = 1\n", "ב$זיך"),
        ("לאז זיך\u{05BE}ב$ג = 1\n", "let זיך\u{05BE}ב$ג = 1\n", "זיך\u{05BE}ב$ג"),
    ])
    func aKeywordWordInsideANameIsLeftAlone(source: String, output: String, identifier: String) throws {
        let parsed = try W03.parseDecoded(source)
        expectScalars(parsed.lexed.output, output, "converted text of \(fp(source))")
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
        #expect(parsed.names.count == 1)
        if let use = parsed.names.first {
            expectScalars(use.text, identifier, "name text")
            #expect(use.keywordSpelling == nil, "the name was keyword-converted")
            #expect(use.occurrence == .declaration)
        }
        // Only `לאז` is converted.
        #expect(parsed.keywords.map { fp($0.text) } == [fp("לאז")])
        let converted = parsed.lexed.tokens.filter { $0.keywordSpelling != nil }
        #expect(converted.count == 1, "converted tokens: \(converted.map { fp($0.text) })")
    }

    @Test func aKeywordWordInsideANameIsLeftAloneInAUse() throws {
        let source = "לאז זיך$ב = 1\nלאז ג = זיך$ב\n"
        let parsed = try W03.parseDecoded(source)
        expectScalars(parsed.lexed.output, "let זיך$ב = 1\nlet ג = זיך$ב\n", "converted text")
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { "\($0.position): \($0.message)" })")
        let rendered = parsed.names.map { W03.render($0) }
        let expected = [
            W03.render(line: 1, role: .value, occurrence: .declaration, keyword: nil, name: "זיך$ב"),
            W03.render(line: 2, role: .value, occurrence: .declaration, keyword: nil, name: "ג"),
            W03.render(line: 2, role: .value, occurrence: .reference, keyword: nil, name: "זיך$ב"),
        ]
        #expect(rendered == expected, "names differ: \(rendered)")
    }

    // MARK: Must keep working

    @Test func aKeywordFollowedByOtherThingsIsStillConverted() throws {
        let cases: [(source: String, output: String)] = [
            ("לאז ג = זיך\n", "let ג = self\n"),
            ("לאז ג = זיך.ב\n", "let ג = self.ב\n"),
            ("לאז ג = (זיך)\n", "let ג = (self)\n"),
            ("לאז ג = זיך + 1\n", "let ג = self + 1\n"),
            ("לאז ג = זיך ?? 1\n", "let ג = self ?? 1\n"),
        ]
        for c in cases {
            let parsed = try W03.parseDecoded(c.source)
            expectScalars(parsed.lexed.output, c.output, "converted text of \(fp(c.source))")
            #expect(parsed.diagnostics.isEmpty, "\(fp(c.source)): \(parsed.diagnostics.map { $0.message })")
            #expect(
                parsed.keywords.map { fp($0.text) } == [fp("לאז"), fp("זיך")],
                "\(fp(c.source)): keywords \(parsed.keywords.map { fp($0.text) })")
        }
    }

    @Test func closureParametersAreOneNameEach() throws {
        let source = "לאז ג = { $0 + $1 }\n"
        let parsed = try W03.parseDecoded(source)
        expectScalars(parsed.lexed.output, "let ג = { $0 + $1 }\n", "converted text")
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { $0.message })")
        let rendered = parsed.names.map { W03.render($0) }
        let expected = [
            W03.render(line: 1, role: .value, occurrence: .declaration, keyword: nil, name: "ג"),
            W03.render(line: 1, role: .value, occurrence: .reference, keyword: nil, name: "$0"),
            W03.render(line: 1, role: .value, occurrence: .reference, keyword: nil, name: "$1"),
        ]
        #expect(rendered == expected, "names differ: \(rendered)")
        w03CheckInvariants(try W03.lexDecoded(source), input: source, "closure parameters")
    }

    @Test func aLeadingDollarWordIsOneNameAndIsNotKeywordConverted() throws {
        // `$צאל` (projected value) and `$זיך` are single dollar identifiers in Swift.
        try checkLeadingDollar(["$צאל", "$זיך", "$צאל1"])
    }

    /// Bug-describing: a leading-`$` word with a further `$` inside is still one identifier.
    @Test func aLeadingDollarWordWithAnotherDollarInsideIsOneName() throws {
        try checkLeadingDollar(["$א$ב", "$זיך$ב", "$צאל$"])
    }

    private func checkLeadingDollar(_ identifiers: [String]) throws {
        for identifier in identifiers {
            let source = "לאז ג = \(identifier)\n"
            let parsed = try W03.parseDecoded(source)
            expectScalars(parsed.lexed.output, "let ג = \(identifier)\n", "converted text of \(fp(source))")
            #expect(parsed.diagnostics.isEmpty, "\(fp(source)): \(parsed.diagnostics.map { $0.message })")
            let rendered = parsed.names.map { W03.render($0) }
            let expected = [
                W03.render(line: 1, role: .value, occurrence: .declaration, keyword: nil, name: "ג"),
                W03.render(line: 1, role: .value, occurrence: .reference, keyword: nil, name: identifier),
            ]
            #expect(rendered == expected, "\(fp(source)): names differ: \(rendered)")
            #expect(parsed.keywords.map { fp($0.text) } == [fp("לאז")])
        }
    }

    @Test func dollarInStringTextAndCommentsIsUntouched() throws {
        let source = "לאז ג = \"א$ב זיך$ב $0\" // א$ב זיך$ב $0\n/* א$ב זיך$ב */\n"
        let parsed = try W03.parseDecoded(source)
        expectScalars(
            parsed.lexed.output, "let ג = \"א$ב זיך$ב $0\" // א$ב זיך$ב $0\n/* א$ב זיך$ב */\n", "converted text")
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { $0.message })")
        #expect(parsed.names.map { fp($0.text) } == [fp("ג")], "names: \(parsed.names.map { fp($0.text) })")
        #expect(parsed.keywords.map { fp($0.text) } == [fp("לאז")])
        w03CheckInvariants(parsed.lexed, input: source, "string and comment text")
    }

    @Test func dollarInsideAStringInterpolationNameIsOneName() throws {
        let source = "לאז א$ב = 1\nלאז ג = \"x /(א$ב) y\"\n"
        let parsed = try W03.parseDecoded(source)
        #expect(parsed.diagnostics.isEmpty, "\(parsed.diagnostics.map { $0.message })")
        #expect(
            parsed.names.map { fp($0.text) } == [fp("א$ב"), fp("ג"), fp("א$ב")],
            "names: \(parsed.names.map { fp($0.text) })")
    }
}
