// W04.3: Mode C maps every line with `#sourceLocation`; the source map maps every Mode C token
// back to its `.gikh` position and Yiddish word.
// Plan: docs/w04-test-plan.md section 4 (4.1 the directive, 4.2 the full map of `sourcemap`,
// 4.3 the file format, 4.4 invariants on every corpus map, 4.5 `gikhPosition`). Fixtures:
// Tests/Fixtures/W04/corpus. Yiddish is compared by scalars or through fingerprints (`fp`).

import Testing
import GikhCore

@Suite struct W04_3_SourceMap {

    // MARK: 4.1 The directive maps every line

    @Test(arguments: W04.corpusNames)
    func theDirectiveIsLineOneAndTheRestHasTheInputsLines(name: String) throws {
        let input = Array(try W04.input(name).unicodeScalars)
        let text = Array(try W04.transpile(name).text.unicodeScalars)
        let directive = Array(BToC.sourceLocationDirective(gikhPath: W04.gikhPath(name)).unicodeScalars)
        guard text.count >= directive.count, Array(text[0..<directive.count]) == directive else {
            Issue.record("\(name): line 1 is not the directive")
            return
        }
        let rest = Array(text[directive.count...])
        #expect(
            W04.lineEndCount(rest) == W04.lineEndCount(input),
            "\(name): \(W04.lineEndCount(rest)) lines after the directive, \(W04.lineEndCount(input)) in Mode B")
        #expect(
            W04.positions(rest, utf8Columns: false).last?.line == W04.positions(input, utf8Columns: false).last?.line,
            "\(name): the last line numbers differ")
    }

    // MARK: 4.2 The full map of `sourcemap`

    static let sourcemapRows: [W04.Row] = [
        (2, 1, 1, 3, .keyword, "import", "אימפארט"),
        (2, 8, 1, 11, .module, "_פרוב", "״פרוב"),
        (3, 1, 2, 3, .keyword, "struct", "סטרוקטור"),
        (3, 8, 2, 12, .name, "״ב", "״ב"),
        (3, 12, 2, 14, .text, ":", ":"),
        (3, 14, 2, 16, .name, "״בליק", "״בליק"),
        (3, 25, 2, 22, .text, "{", "{"),
        (4, 5, 3, 7, .keyword, "var", "בייטל"),
        (4, 9, 3, 13, .fallback, "body", "גוף"),
        (4, 13, 3, 16, .text, ":", ":"),
        (4, 15, 3, 18, .name, "״שורה", "״שורה"),
        (4, 26, 3, 24, .text, "{", "{"),
        (4, 28, 3, 27, .text, "\"", "\""),
        (4, 29, 3, 28, .text, "\\(", "/("),
        (4, 31, 3, 30, .text, "1", "1"),
        (4, 33, 3, 32, .text, "/", "\\"),
        (4, 35, 3, 34, .text, "1", "1"),
        (4, 36, 3, 35, .text, ")", ")"),
        (4, 37, 3, 36, .text, "\"", "\""),
        (4, 39, 3, 39, .text, "}", "}"),
        (5, 1, 4, 3, .text, "}", "}"),
    ]

    static func sourcemapMap() throws -> SourceMap {
        try W04.transpile("sourcemap").sourceMap
    }

    @Test func theSourcemapFixtureHasExactlyTheExpectedMap() throws {
        let map = try Self.sourcemapMap()
        expectScalars(map.gikhPath, "/fixtures/sourcemap.gikh", "gikhPath")
        #expect(map.entries.count == Self.sourcemapRows.count)
        #expect(map.entries.map { fp($0) } == Self.sourcemapRows.map { fp(W04.entry($0)) })
    }

    // MARK: 4.3 The file format

    /// A text field as the format writes it, built independently of the implementation: `\` as
    /// `\\`, tab `\t`, line feed `\n`, carriage return `\r`.
    private static func escaped(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            switch c.value {
            case 0x5C: out.append(contentsOf: "\\\\".unicodeScalars)
            case 0x09: out.append(contentsOf: "\\t".unicodeScalars)
            case 0x0A: out.append(contentsOf: "\\n".unicodeScalars)
            case 0x0D: out.append(contentsOf: "\\r".unicodeScalars)
            default: out.append(c)
            }
        }
        return String(out)
    }

    @Test func serializedIsExactlyTheFormat() throws {
        var expected = "gikh-source-map 1\ngikh\t/fixtures/sourcemap.gikh\n"
        for r in Self.sourcemapRows {
            expected += "\(r.0)\t\(r.1)\t\(r.2)\t\(r.3)\t\(r.4.rawValue)\t\(Self.escaped(r.5))\t\(Self.escaped(r.6))\n"
        }
        // Spot checks of the escaping, written out by hand (entries 14 and 16).
        #expect(W04.containsScalars(expected, "4\t29\t3\t28\ttext\t\\\\(\t/(\n"))
        #expect(W04.containsScalars(expected, "4\t33\t3\t32\ttext\t/\t\\\\\n"))
        expectScalars(try Self.sourcemapMap().serialized(), expected, "serialized()")
    }

    @Test func parseReadsTheSerializedMapBack() throws {
        let map = try Self.sourcemapMap()
        let parsed = try SourceMap.parse(map.serialized())
        expectScalars(parsed.gikhPath, map.gikhPath, "gikhPath")
        #expect(parsed.entries.map { fp($0) } == map.entries.map { fp($0) })
    }

    @Test func escapesRoundTrip() throws {
        let text = "\"x\ny\r\tz\\\""
        #expect(scalars(text) == [0x22, 0x78, 0x0A, 0x79, 0x0D, 0x09, 0x7A, 0x5C, 0x22])
        let map = SourceMap(
            gikhPath: "/a\tb\\c",
            entries: [
                SourceMapEntry(
                    kind: .text, swiftLine: 2, swiftColumn: 1, gikhLine: 1, gikhColumn: 1, swiftText: text,
                    gikhText: text)
            ])
        let expected =
            "gikh-source-map 1\ngikh\t/a\\tb\\\\c\n2\t1\t1\t1\ttext\t\"x\\ny\\r\\tz\\\\\"\t\"x\\ny\\r\\tz\\\\\"\n"
        expectScalars(map.serialized(), expected, "serialized() with escapes")
        let parsed = try SourceMap.parse(expected)
        #expect(fp(parsed) == fp(map))
    }

    struct MalformedCase: Sendable, CustomTestStringConvertible {
        let label: String
        let text: String
        let line: Int
        var testDescription: String { label }
    }

    /// A valid map with one seven-field entry; the entry-line cases below change one field of it.
    static let validHead = "gikh-source-map 1\ngikh\t/x\n"
    static let validEntry = "2\t1\t1\t1\ttext\ta\ta\n"

    static let malformedCases: [MalformedCase] = [
        MalformedCase(label: "empty text", text: "", line: 1),
        MalformedCase(label: "version 2", text: "gikh-source-map 2\n", line: 1),
        MalformedCase(label: "no gikh line", text: "gikh-source-map 1\n", line: 2),
        MalformedCase(label: "six fields", text: validHead + "2\t1\t1\t1\ttext\ta\n", line: 3),
        MalformedCase(label: "unknown kind name2", text: validHead + "2\t1\t1\t1\tname2\ta\ta\n", line: 3),
        MalformedCase(label: "swiftLine 0", text: validHead + "0\t1\t1\t1\ttext\ta\ta\n", line: 3),
        MalformedCase(label: "swiftLine 01", text: validHead + "01\t1\t1\t1\ttext\ta\ta\n", line: 3),
        MalformedCase(label: "unknown escape", text: validHead + "2\t1\t1\t1\ttext\ta\\qb\ta\n", line: 3),
        MalformedCase(label: "lone backslash at a field end", text: validHead + "2\t1\t1\t1\ttext\ta\\\ta\n", line: 3),
        MalformedCase(label: "no final line end", text: "gikh-source-map 1\ngikh\t/x", line: 2),
    ]

    @Test(arguments: malformedCases)
    func parseRejectsMalformedText(_ c: MalformedCase) {
        expectMalformed(line: c.line, c.label) {
            try SourceMap.parse(c.text)
        }
    }

    /// The control for the entry-line cases above: the unchanged seven-field map parses.
    @Test func theUnchangedSevenFieldMapParses() throws {
        let parsed = try SourceMap.parse(Self.validHead + Self.validEntry)
        #expect(
            fp(parsed)
                == fp(
                    SourceMap(
                        gikhPath: "/x",
                        entries: [W04.entry((2, 1, 1, 1, .text, "a", "a"))])))
    }

    @Test func theMapFileNameFollowsTheSwiftFileName() {
        #expect(SourceMap.fileName(forSwiftFile: "main.swift") == "main.gikhmap")
        #expect(SourceMap.fileName(forSwiftFile: "a.b.swift") == "a.b.gikhmap")
        #expect(SourceMap.fileName(forSwiftFile: "x") == "x.gikhmap")
        #expect(SourceMap.fileName(forSwiftFile: "x.swift.txt") == "x.swift.txt.gikhmap")
    }

    // MARK: 4.4 Every corpus map

    @Test(arguments: W04.corpusNames)
    func everyCorpusMapSatisfiesTheInvariants(name: String) throws {
        let b = Array(try W04.input(name).unicodeScalars)
        let file = try W04.transpile(name)
        let c = Array(file.text.unicodeScalars)
        let cPositions = W04.positions(c, utf8Columns: true)
        let bPositions = W04.positions(b, utf8Columns: false)
        let keywordSpellings = Set(try W04.table().rows.map { Array($0.english.unicodeScalars) })
        let entries = file.sourceMap.entries
        #expect(!entries.isEmpty, "\(name): no entries")
        expectScalars(file.sourceMap.gikhPath, W04.gikhPath(name), "\(name): gikhPath")

        var covered = [Bool](repeating: false, count: c.count)
        var previousEnd: Int? = nil  // scalar index in C just past the previous entry
        var previousStart: (Int, Int)? = nil
        for entry in entries {
            let what = "\(name): \(fp(entry))"
            let swift = Array(entry.swiftText.unicodeScalars)
            let gikh = Array(entry.gikhText.unicodeScalars)

            // 5. No empty text, no marker as gikhText.
            #expect(!swift.isEmpty && !gikh.isEmpty, "\(what): empty text")
            #expect(!(gikh.count == 1 && W04.markers.contains(gikh[0])), "\(what): gikhText is a marker")

            // 1. Increasing (swiftLine, swiftColumn) order.
            if let p = previousStart {
                #expect(
                    (entry.swiftLine, entry.swiftColumn) > p, "\(what): not after the previous entry")
            }
            previousStart = (entry.swiftLine, entry.swiftColumn)

            // 3. swiftLine == gikhLine + 1.
            #expect(entry.swiftLine == entry.gikhLine + 1, "\(what): swiftLine is not gikhLine + 1")

            // 2. swiftText is in C at its position (byte columns); gikhText in B (scalar columns).
            if let start = W04.index(of: LineColumn(line: entry.swiftLine, column: entry.swiftColumn), in: cPositions),
                start < c.count
            {
                let end = start + swift.count
                #expect(end <= c.count && Array(c[start..<min(end, c.count)]) == swift, "\(what): swiftText not found in Mode C")
                // 1. No overlap with the previous entry.
                if let previousEnd {
                    #expect(previousEnd <= start, "\(what): overlaps the previous entry")
                }
                previousEnd = end
                for i in start..<min(end, c.count) { covered[i] = true }
            } else {
                Issue.record("\(what): no Mode C scalar starts at \(entry.swiftLine):\(entry.swiftColumn)")
            }
            if let start = W04.index(of: LineColumn(line: entry.gikhLine, column: entry.gikhColumn), in: bPositions),
                start < b.count
            {
                let end = start + gikh.count
                #expect(end <= b.count && Array(b[start..<min(end, b.count)]) == gikh, "\(what): gikhText not found in Mode B")
            } else {
                Issue.record("\(what): no Mode B scalar starts at \(entry.gikhLine):\(entry.gikhColumn)")
            }

            // 6. Kinds.
            let differs = swift != gikh
            let isKeywordSpelling = keywordSpellings.contains(swift)
            #expect(
                (entry.kind == .keyword) == (differs && isKeywordSpelling),
                "\(what): kind keyword must be exactly a changed English keyword spelling")
            if entry.kind == .text || entry.kind == .name,
                !gikh.contains("/"), !gikh.contains("\\")
            {
                #expect(!differs, "\(what): a text or name entry without a slash changed its text")
            }
        }

        // 4. Removing every swiftText and line 1 leaves only spaces, tabs and line ends.
        for i in 0..<c.count where !covered[i] && cPositions[i].line > 1 {
            let v = c[i].value
            #expect(
                v == 0x20 || v == 0x09 || v == 0x0A || v == 0x0D,
                "\(name): Mode C scalar U+\(String(v, radix: 16, uppercase: true)) at \(cPositions[i]) is not in any entry")
        }
    }

    // MARK: 4.5 gikhPosition

    struct PositionCase: Sendable, CustomTestStringConvertible {
        let line: Int
        let swiftColumn: Int
        let result: LineColumn?
        var testDescription: String { "\(line):\(swiftColumn) -> \(fp(result))" }
    }

    static func p(_ line: Int, _ column: Int, _ result: (Int, Int)?) -> PositionCase {
        PositionCase(line: line, swiftColumn: column, result: result.map { LineColumn(line: $0.0, column: $0.1) })
    }

    static let positionCases: [PositionCase] = [
        p(1, 1, (1, 3)),
        p(1, 3, (1, 3)),
        p(1, 8, (1, 11)),
        p(1, 10, (1, 11)),
        p(2, 1, (2, 3)),
        p(2, 12, (2, 14)),
        p(2, 16, (2, 17)),
        p(3, 9, (3, 13)),
        p(3, 10, (3, 13)),
        p(3, 17, (3, 19)),
        p(3, 25, (3, 24)),
        p(3, 29, (3, 28)),
        p(3, 30, (3, 28)),
        p(3, 33, (3, 32)),
        p(3, 45, (3, 40)),
        p(4, 1, (4, 3)),
        p(4, 2, (4, 4)),
        p(5, 1, nil),
    ]

    @Test(arguments: positionCases)
    func gikhPositionFollowsTheRules(_ c: PositionCase) throws {
        let map = try Self.sourcemapMap()
        #expect(map.gikhPosition(line: c.line, swiftColumn: c.swiftColumn) == c.result)
    }
}
