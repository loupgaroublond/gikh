// W04.1: B→C on the fixture corpus matches the golden Mode C files byte for byte.
// Plan: docs/w04-test-plan.md section 2 (2.1 goldens, 2.2 other B→C behaviour). Fixtures:
// Tests/Fixtures/W04/corpus (`X.gikh` Mode B in, `X.expected` the complete Mode C file), the
// fixture lexicon (T) and the fixture fallback table (F). Text is compared by scalars and bytes.

import Testing
import GikhCore

@Suite struct W04_1_Golden {

    // MARK: 2.1 Goldens

    @Test(arguments: W04.corpusNames)
    func modeCIsTheGoldenFileScalarForScalarAndByteForByte(name: String) throws {
        let file = try W04.transpile(name)
        let expected = try W04.expected(name)
        expectScalars(file.text, expected, "\(name): Mode C text")
        #expect(Array(file.text.utf8) == Array(expected.utf8), "\(name): Mode C UTF-8 bytes")
    }

    // MARK: 2.2.1 The directive

    @Test func theDirectiveEscapesBackslashesAndQuotes() {
        let path = #"/a "b"\c.gikh"#
        #expect(scalars(path) == scalars("/a \u{22}b\u{22}\u{5C}c.gikh"))
        let expected = #"#sourceLocation(file: "/a \"b\"\\c.gikh", line: 1)"# + "\n"
        expectScalars(BToC.sourceLocationDirective(gikhPath: path), expected, "directive")
        #expect(BToC.headerLineCount == 1)
    }

    @Test func anEmptyFileGivesTheDirectiveAlone() throws {
        let expected = "#sourceLocation(file: \"/e.gikh\", line: 1)\n"
        expectScalars(BToC.sourceLocationDirective(gikhPath: "/e.gikh"), expected, "directive for /e.gikh")
        let file = try BToC.transpile("", gikhPath: "/e.gikh", dictionaries: try W04.dictionaries())
        expectScalars(file.text, expected, "empty input")
    }

    // MARK: 2.2.2 Line structure

    @Test(arguments: W04.corpusNames)
    func modeCHasOneLineMoreThanModeBAndStartsWithTheDirective(name: String) throws {
        let input = try W04.input(name)
        let file = try W04.transpile(name)
        #expect(
            W04.lineEndCount(file.text) == W04.lineEndCount(input) + 1,
            "\(name): \(W04.lineEndCount(file.text)) line ends in Mode C, \(W04.lineEndCount(input)) in Mode B")
        let directive = Array(BToC.sourceLocationDirective(gikhPath: W04.gikhPath(name)).unicodeScalars)
        let text = Array(file.text.unicodeScalars)
        #expect(
            text.count >= directive.count && Array(text[0..<directive.count]) == directive,
            "\(name): the first line is not the directive")
    }

    // MARK: 2.2.3 ModuleName.compiled

    struct ModuleCase: Sendable, CustomTestStringConvertible {
        let name: String
        let compiled: String
        var testDescription: String { "\(hexScalars(name)) -> \(hexScalars(compiled))" }
    }

    static let moduleCases: [ModuleCase] = [
        ModuleCase(name: "\u{05F4}פרוב\u{05BE}מאדול", compiled: "_פרוב_מאדול"),
        ModuleCase(name: "\u{05F4}\u{05D4}\u{05F3}", compiled: "_\u{05D4}_"),
        ModuleCase(name: "פראסט", compiled: "פראסט"),
        ModuleCase(name: "\u{05E4}\u{05BC}ראסט", compiled: "\u{05E4}\u{05BC}ראסט"),
        ModuleCase(name: "", compiled: ""),
        ModuleCase(name: "abc_1", compiled: "abc_1"),
    ]

    @Test(arguments: moduleCases)
    func moduleNameCompiledReplacesGershayimMaqafAndGeresh(_ c: ModuleCase) {
        expectScalars(ModuleName.compiled(c.name), c.compiled, "ModuleName.compiled(\(fp(c.name)))")
    }

    // MARK: 2.2.4 Lexer errors are wrapped

    @Test func lexerErrorsAreWrapped() throws {
        let d = try W04.dictionaries()
        expectBToCError(
            .modeB(
                .markerInsideToken(
                    marker: "\u{200F}", position: TextPosition(offset: 5, utf8Offset: 9, line: 1, column: 6)))
        ) {
            try BToC.transpile("לאז א\u{200F}ב = 1\n", gikhPath: "/l.gikh", dictionaries: d)
        }
    }

    // MARK: 2.2.5 #sourceLocation in the source is refused

    @Test func aSourceLocationDirectiveInTheSourceIsRefused() throws {
        let d = try W04.dictionaries()
        expectBToCError(
            .sourceLocationDirective(position: TextPosition(offset: 2, utf8Offset: 6, line: 1, column: 3))
        ) {
            try BToC.transpile(
                "\u{200F}\u{2067}#קוואל\u{05BE}ארט()\u{2069}\n", gikhPath: "/s.gikh", dictionaries: d)
        }
    }

    // MARK: 2.2.6 Syntax errors are not B→C errors

    @Test func syntaxErrorsAreConvertedAnyway() throws {
        let file = try BToC.transpile(
            "\u{200F}\u{2067}לאז = \u{2069}\n", gikhPath: "/p.gikh", dictionaries: try W04.dictionaries())
        expectScalars(file.text, "#sourceLocation(file: \"/p.gikh\", line: 1)\nlet = \n", "syntax error input")
    }

    // MARK: 2.2.7 Names pass through even when they look English

    @Test func latinNamesAndLatinKeywordsPassThroughAsNames() throws {
        let path = "/n.gikh"
        let file = try BToC.transpile("לאז x = func\n", gikhPath: path, dictionaries: try W04.dictionaries())
        expectScalars(
            file.text, BToC.sourceLocationDirective(gikhPath: path) + "let x = func\n", "Latin name and keyword")
        for word in ["x", "func"] {
            let matches = file.sourceMap.entries.filter { W04.same($0.swiftText, word) }
            #expect(matches.count == 1, "\(word): \(matches.map { fp($0) })")
            for entry in matches {
                #expect(entry.kind == .name, "\(word): \(fp(entry))")
                expectScalars(entry.gikhText, word, "\(word): gikhText")
            }
        }
    }
}
