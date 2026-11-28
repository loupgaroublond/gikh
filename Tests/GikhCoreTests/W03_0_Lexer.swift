// W03.0: what belongs to no single criterion. The fixtures are what they should be (exactly the
// files of the plan, well-formed, no raw invisible characters), the escape decoder is strict, the
// token stream of every `.gikh` fixture is lossless with exact positions in four units, and
// `BidiMarker.isMarker` is exactly the five markers.
// Plan: docs/w03-test-plan.md sections 0 and 8.

import Foundation
import Testing
import GikhCore

@Suite struct W03_0_Lexer {

    // MARK: Fixtures

    @Test(arguments: W03.fixtureDirectories)
    func fixtureDirectoryHasExactlyTheExpectedFiles(directory: String) throws {
        let url = W03.fixtureURL(directory)
        let listed = try FileManager.default.contentsOfDirectory(atPath: url.path)
            .filter { $0 != ".DS_Store" }  // the one file Finder adds on its own
            .sorted()
        let expected = W03.expectedFiles(in: directory)
        #expect(!expected.isEmpty)
        #expect(listed == expected)
    }

    @Test(arguments: W03.allFixtureFiles)
    func fixtureFileIsWellFormed(relative: String) throws {
        let raw = try W03.rawText(relative)
        let scalars = Array(raw.unicodeScalars)
        // Ends with exactly one line end; no trailing blank line; no carriage returns.
        #expect(scalars.last?.value == 0x0A, "\(relative) does not end with a line end")
        if scalars.count >= 2 {
            #expect(scalars[scalars.count - 2].value != 0x0A, "\(relative) ends with a blank line")
        }
        #expect(!scalars.contains { $0.value == 0x0D }, "\(relative) has a carriage return")
        // No trailing whitespace on any line.
        var previous: Unicode.Scalar? = nil
        for (index, s) in scalars.enumerated() {
            if s.value == 0x0A, let p = previous, p.value == 0x20 || p.value == 0x09 {
                Issue.record("\(relative): trailing whitespace before scalar \(index)")
            }
            previous = s
        }
        // No raw invisible, format, control (except line end), bidi or default-ignorable scalar, no
        // presentation form: invisible characters appear only in the escaped notation.
        for (index, s) in scalars.enumerated() where s.value != 0x0A {
            let category = s.properties.generalCategory
            let forbidden =
                category == .format || category == .control || category == .lineSeparator
                || category == .paragraphSeparator || category == .privateUse || category == .unassigned
                || category == .surrogate || s.properties.isBidiControl || s.properties.isDefaultIgnorableCodePoint
                || (0xFB1D...0xFB4F).contains(s.value) || s.value == 0x09
                || (category == .spaceSeparator && s.value != 0x20)
            #expect(!forbidden, "\(relative): raw scalar U+\(String(s.value, radix: 16, uppercase: true)) at scalar \(index)")
        }
        // The escaped notation decodes (the lexicon files use YAML escapes instead and have none).
        if !relative.hasPrefix("lexicon/") {
            _ = try W03.decode(raw)
        }
    }

    // MARK: The decoder

    @Test func decoderDecodesEveryEscapeAndCopiesEverythingElse() throws {
        expectScalars(try W03.decode("⟨RLM⟩"), [0x200F])
        expectScalars(try W03.decode("⟨RLI⟩"), [0x2067])
        expectScalars(try W03.decode("⟨LRI⟩"), [0x2066])
        expectScalars(try W03.decode("⟨FSI⟩"), [0x2068])
        expectScalars(try W03.decode("⟨PDI⟩"), [0x2069])
        expectScalars(try W03.decode("⟨U+05B7⟩"), [0x05B7])
        expectScalars(try W03.decode("⟨U+FB2E⟩"), [0xFB2E])
        expectScalars(try W03.decode("⟨U+0023⟩"), [0x23])
        expectScalars(try W03.decode("⟨U+1F600⟩"), [0x1F600])
        expectScalars(try W03.decode("⟨U+10FFFF⟩"), [0x10FFFF])
        expectScalars(try W03.decode("א⟨RLM⟩ב c⟨U+05B7⟩"), [0x05D0, 0x200F, 0x05D1, 0x20, 0x63, 0x05B7])
        expectScalars(try W03.decode(""), [])
    }

    @Test func decoderDoesNotNormalize() throws {
        // A pointed letter and its presentation form stay what they are.
        expectScalars(try W03.decode("\u{05D0}\u{05B7}"), [0x05D0, 0x05B7])
        expectScalars(try W03.decode("\u{FB2E}"), [0xFB2E])
        expectScalars(try W03.decode("\u{05D5}\u{05D5}\u{FB2E}"), [0x05D5, 0x05D5, 0xFB2E])
    }

    static let malformedEscapes: [String] = [
        "⟨", "⟩", "⟨⟩", "⟨RLM", "RLM⟩", "a⟩b", "⟨RLM⟩⟩", "⟨⟨RLM⟩⟩", "⟨RLM⟨RLM⟩",
        "⟨rlm⟩", "⟨ RLM⟩", "⟨RLM ⟩", "⟨LRM⟩", "⟨XYZ⟩", "⟨RLMX⟩",
        "⟨U+⟩", "⟨U+200⟩", "⟨U+200f⟩", "⟨U+20 0F⟩", "⟨U+00G0⟩", "⟨U+0000200F⟩", "⟨U+000200F⟩",
        "⟨u+200F⟩", "⟨U200F⟩", "⟨U+D800⟩", "⟨U+DFFF⟩", "⟨U+110000⟩", "⟨U+27E8⟩", "⟨U+27E9⟩", "⟨U+א⟩",
    ]

    @Test(arguments: W03_0_Lexer.malformedEscapes)
    func decoderRejectsMalformedEscapes(escaped: String) {
        #expect(throws: W03Failure.self) { try W03.decode(escaped) }
    }

    // MARK: Roles and keywords files

    @Test(arguments: W03.corpusNames)
    func theRolesFileParsesAndStaysInsideTheSource(name: String) throws {
        let source = try W03.fixture("corpus/\(name).gikh")
        let lineCount = try W03.splitLines(source, file: "\(name).gikh").count
        let rendered = try W03.expectedRoles("corpus/\(name).roles")
        #expect(!rendered.isEmpty)
        let raw = try W03.rawText("corpus/\(name).roles")
        let lines = try W03.splitLines(raw, file: "\(name).roles").filter { !W03.isCommentOrEmpty($0) }
        #expect(lines.count == rendered.count)
        var previous = 0
        for line in lines {
            let number = Int(W03.splitFields(line, parts: 5)[0]) ?? -1
            #expect((1...lineCount).contains(number), "\(name).roles: line \(number) is outside the source")
            #expect(number >= previous, "\(name).roles: lines are not in source order")
            previous = number
        }
    }

    @Test func theContextualKeywordsFileParsesAndStaysInsideTheSource() throws {
        let source = try W03.fixture("corpus/contextual.gikh")
        let lineCount = try W03.splitLines(source, file: "contextual.gikh").count
        let rendered = try W03.expectedKeywords("corpus/contextual.keywords")
        #expect(rendered.count == 19)
        let raw = try W03.rawText("corpus/contextual.keywords")
        let lines = try W03.splitLines(raw, file: "contextual.keywords").filter { !W03.isCommentOrEmpty($0) }
        #expect(lines.count == rendered.count)
        var previous = 0
        for line in lines {
            let number = Int(W03.splitFields(line, parts: 3)[0]) ?? -1
            #expect((1...lineCount).contains(number))
            #expect(number >= previous)
            previous = number
        }
    }

    // MARK: Lossless token streams

    @Test(arguments: W03.allGikhFixtures)
    func tokensCoverTheSourceExactlyWithExactPositions(relative: String) throws {
        let input = try W03.fixture("\(relative).gikh")
        let lexed = try W03.lexDecoded(input)
        #expect(!lexed.tokens.isEmpty)
        w03CheckInvariants(lexed, input: input, relative)
    }

    @Test func theEmptyTextHasNoTokensAndNoOutput() throws {
        let lexed = try W03.lexDecoded("")
        #expect(lexed.tokens.isEmpty)
        expectScalars(lexed.source, "")
        expectScalars(lexed.output, "")
    }

    // MARK: Positions across line ends

    @Test func positionsAcrossCRLFAndLoneCRAndLF() throws {
        let input = "\u{05DC}\u{05D0}\u{05D6} \u{05D0} = 1\r\n\u{05DC}\u{05D0}\u{05D6} \u{05D1} = 2\r\u{05DC}\u{05D0}\u{05D6} \u{05D2} = 3\n"
        let lexed = try W03.lexDecoded(input)
        w03CheckInvariants(lexed, input: input, "line ends")

        let lets = lexed.tokens.filter {
            $0.kind == .word && scalars($0.text) == [0x05DC, 0x05D0, 0x05D6]
        }
        #expect(lets.map { fp($0.range.start) } == [fp(pos(0, 0, 1, 1)), fp(pos(11, 15, 2, 1)), fp(pos(21, 29, 3, 1))])

        let newlines = lexed.tokens.filter { $0.kind == .newline }
        #expect(newlines.count == 3)
        if newlines.count == 3 {
            expectScalars(newlines[0].text, "\r\n", "first newline")
            expectScalars(newlines[1].text, "\r", "second newline")
            expectScalars(newlines[2].text, "\n", "third newline")
            #expect(fp(newlines[0].range.start) == fp(pos(9, 13, 1, 10)))
            #expect(fp(newlines[1].range.start) == fp(pos(20, 28, 2, 10)))
            #expect(fp(newlines[2].range.start) == fp(pos(30, 42, 3, 10)))
        }
    }

    @Test func noScalarOtherThanTheThreeLineEndsEndsALine() throws {
        // U+2028, U+2029 and U+0085 are not line ends: the column keeps counting. They are not valid
        // in code either, so they are placed inside a string, where they are text.
        let input = "\"a\u{2028}b\u{2029}c\u{0085}d\"\n"
        let lexed = try W03.lexDecoded(input)
        w03CheckInvariants(lexed, input: input, "unicode line separators")
        let close = lexed.tokens.filter { $0.kind == .stringClose }
        #expect(close.count == 1)
        if let token = close.first {
            #expect(fp(token.range.start) == fp(pos(8, 13, 1, 9)))
        }
        #expect(lexed.tokens.filter { $0.kind == .newline }.count == 1)
    }

    // MARK: Markers

    @Test func isMarkerIsTrueForExactlyTheFiveMarkers() {
        var found: [UInt32] = []
        for value in UInt32(0x2000)...UInt32(0x206F) {
            if let scalar = Unicode.Scalar(value), BidiMarker.isMarker(scalar) { found.append(value) }
        }
        #expect(found == [0x200F, 0x2066, 0x2067, 0x2068, 0x2069])
        #expect(!BidiMarker.isMarker("\u{200E}"))
        #expect(!BidiMarker.isMarker("\u{200B}"))
        #expect(!BidiMarker.isMarker("\u{061C}"))
        #expect(!BidiMarker.isMarker("\u{202B}"))
        #expect(!BidiMarker.isMarker("a"))
        #expect(BidiMarker.rlm.value == 0x200F)
        #expect(BidiMarker.lri.value == 0x2066)
        #expect(BidiMarker.rli.value == 0x2067)
        #expect(BidiMarker.fsi.value == 0x2068)
        #expect(BidiMarker.pdi.value == 0x2069)
    }
}
