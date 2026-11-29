// W04.9: the detail of a declaration modifier (`private(set)`, `unowned(safe)`, `nonisolated(unsafe)`)
// is written in English in Mode C when it is a keyword row's word (D-0041, task 0075).
//
// swift-syntax 604 makes the word inside the parentheses an identifier, not a keyword, so B→C left
// the Yiddish word in place and the compiler said `expected 'set' as subject of 'private' modifier`.
// Required: B→C writes the row's English and records it as a `keyword` entry, and C→B writes the
// Yiddish word back, so B→C→B is byte-exact and `verify` passes on the file.
//
// Fixtures: Tests/Fixtures/W04/modifier-details (a copy of the W04 fixture lexicon with placeholder
// rows for the modifier words, and `corpus/details.gikh` with its golden `details.expected`).
// Every Mode C and Mode B text is compared by scalars and by UTF-8 bytes; nothing is stripped.
// Invisible characters are written `\u{...}`; the fixtures use the escaped notation of W04.decode.

import Testing
import GikhCore

@Suite struct W04_9_ModifierDetails {

    // MARK: Tables and helpers

    static func lexicon() throws -> Lexicon {
        let dir = "modifier-details/lexicon"
        return try Lexicon.load(
            canonical: SourceText(text: try W04.fixture("\(dir)/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W04.fixture("\(dir)/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W04.fixture("\(dir)/candidates.yaml"), file: "candidates.yaml"))
    }

    static func table() throws -> KeywordTable { try KeywordTable.generate(from: try lexicon()).table }

    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(keywords: try table(), fallbacks: try W04.fallbackTable())
    }

    static func verifier() throws -> Verifier {
        Verifier(
            keywords: try table(), spellings: SpellingTable.generate(from: try lexicon()),
            fallbacks: try W04.fallbackTable())
    }

    static func fmt(_ text: String) throws -> String {
        try ModeBFormatter.format(text, spellings: SpellingTable.generate(from: try lexicon())).text
    }

    /// The Yiddish word of the keyword row `english`.
    static func y(_ english: String) throws -> String {
        guard let row = try table().rows.first(where: { $0.english == english }) else {
            throw W04Failure("no keyword row for \(english)")
        }
        return row.yiddish
    }

    static let rlm = "\u{200F}"
    static let rli = "\u{2067}"
    static let pdi = "\u{2069}"

    /// Mode B in fmt form: each line is `RLM`, its indentation, `RLI`, the code, `PDI`; a blank line is `RLM`.
    static func modeB(_ lines: [String]) -> String {
        lines.map { line -> String in
            guard !line.isEmpty else { return rlm + "\n" }
            let indent = String(line.prefix { $0 == " " })
            return rlm + indent + rli + String(line.dropFirst(indent.count)) + pdi + "\n"
        }.joined()
    }

    static func header(_ path: String) -> String { BToC.sourceLocationDirective(gikhPath: path) }

    static func transpile(_ text: String, path: String = "/fixtures/d.gikh") throws -> ModeCFile {
        try BToC.transpile(text, gikhPath: path, dictionaries: try dictionaries())
    }

    static func hasEntry(_ map: SourceMap, _ kind: SourceMapEntryKind, _ swiftText: String, _ gikhText: String) -> Bool {
        map.entries.contains { $0.kind == kind && W04.same($0.swiftText, swiftText) && W04.same($0.gikhText, gikhText) }
    }

    static func entries(_ map: SourceMap, line: Int) -> [SourceMapEntry] {
        map.entries.filter { $0.swiftLine == line }
    }

    // MARK: 1. The golden file

    static func details() throws -> String { try W04.fixture("modifier-details/corpus/details.gikh") }

    static func detailsExpected() throws -> String { try W04.fixture("modifier-details/corpus/details.expected") }

    static let detailsPath = "/fixtures/details.gikh"

    @Test func theDetailsFixtureIsInFmtForm() throws {
        let text = try Self.details()
        expectBytes(try Self.fmt(text), text, "fmt(details.gikh)")
    }

    @Test func modeCOfTheDetailsFixtureIsTheGoldenFileByteForByte() throws {
        let file = try Self.transpile(try Self.details(), path: Self.detailsPath)
        let expected = try Self.detailsExpected()
        expectScalars(file.text, expected, "details: Mode C text")
        #expect(Array(file.text.utf8) == Array(expected.utf8), "details: Mode C UTF-8 bytes")
    }

    /// (swiftLine, swiftColumn, gikhLine, gikhColumn, kind, swiftText, gikhText) of the whole map of
    /// `details.gikh`: every detail of a declaration modifier is a `keyword` entry with the English text,
    /// the Mode C columns after it on its line shift by the difference in UTF-8 bytes.
    static let detailsRows: [W04.Row] = [
        (2, 1, 1, 3, .keyword, "struct", "סטרוקטור"),
        (2, 8, 1, 12, .name, "״מונה", "״מונה"),
        (2, 19, 1, 18, .text, "{", "{"),
        (3, 5, 2, 7, .keyword, "private", "פריוואט"),
        (3, 12, 2, 14, .text, "(", "("),
        (3, 13, 2, 15, .keyword, "set", "שטעל"),
        (3, 16, 2, 19, .text, ")", ")"),
        (3, 18, 2, 21, .keyword, "var", "בייטל"),
        (3, 22, 2, 27, .name, "ערך", "ערך"),
        (3, 29, 2, 31, .text, "=", "="),
        (3, 31, 2, 33, .text, "1", "1"),
        (4, 5, 3, 7, .keyword, "fileprivate", "טעקפריוואט"),
        (4, 16, 3, 17, .text, "(", "("),
        (4, 17, 3, 18, .keyword, "set", "שטעל"),
        (4, 20, 3, 22, .text, ")", ")"),
        (4, 22, 3, 24, .keyword, "var", "בייטל"),
        (4, 26, 3, 30, .name, "פנים", "פנים"),
        (4, 35, 3, 35, .text, "=", "="),
        (4, 37, 3, 37, .text, "2", "2"),
        (5, 5, 4, 7, .keyword, "internal", "אינערלעך"),
        (5, 13, 4, 15, .text, "(", "("),
        (5, 14, 4, 16, .keyword, "set", "שטעל"),
        (5, 17, 4, 20, .text, ")", ")"),
        (5, 19, 4, 22, .keyword, "var", "בייטל"),
        (5, 23, 4, 28, .name, "מיט", "מיט"),
        (5, 30, 4, 32, .text, "=", "="),
        (5, 32, 4, 34, .text, "3", "3"),
        (6, 5, 5, 7, .keyword, "package", "פעקל"),
        (6, 12, 5, 11, .text, "(", "("),
        (6, 13, 5, 12, .keyword, "set", "שטעל"),
        (6, 16, 5, 16, .text, ")", ")"),
        (6, 18, 5, 18, .keyword, "var", "בייטל"),
        (6, 22, 5, 24, .name, "חבילה", "חבילה"),
        (6, 33, 5, 30, .text, "=", "="),
        (6, 35, 5, 32, .text, "4", "4"),
        (7, 5, 6, 7, .keyword, "public", "עפנטלעך"),
        (7, 12, 6, 15, .keyword, "internal", "אינערלעך"),
        (7, 20, 6, 23, .text, "(", "("),
        (7, 21, 6, 24, .keyword, "set", "שטעל"),
        (7, 24, 6, 28, .text, ")", ")"),
        (7, 26, 6, 30, .keyword, "var", "בייטל"),
        (7, 30, 6, 36, .name, "ציבור", "ציבור"),
        (7, 41, 6, 42, .text, "=", "="),
        (7, 43, 6, 44, .text, "5", "5"),
        (8, 1, 7, 3, .text, "}", "}"),
        (9, 1, 8, 3, .keyword, "class", "קלאס"),
        (9, 7, 8, 8, .name, "״קאפעטע", "״קאפעטע"),
        (9, 22, 8, 16, .text, "{", "{"),
        (10, 5, 9, 7, .keyword, "unowned", "הפקר"),
        (10, 12, 9, 11, .text, "(", "("),
        (10, 13, 9, 12, .keyword, "safe", "זיכער"),
        (10, 17, 9, 17, .text, ")", ")"),
        (10, 19, 9, 19, .keyword, "var", "בייטל"),
        (10, 23, 9, 25, .name, "א", "א"),
        (10, 25, 9, 26, .text, ":", ":"),
        (10, 27, 9, 28, .name, "״מונה", "״מונה"),
        (10, 37, 9, 33, .text, "?", "?"),
        (11, 5, 10, 7, .keyword, "unowned", "הפקר"),
        (11, 12, 10, 11, .text, "(", "("),
        (11, 13, 10, 12, .keyword, "unsafe", "אומזיכער"),
        (11, 19, 10, 20, .text, ")", ")"),
        (11, 21, 10, 22, .keyword, "var", "בייטל"),
        (11, 25, 10, 28, .name, "ב", "ב"),
        (11, 27, 10, 29, .text, ":", ":"),
        (11, 29, 10, 31, .name, "״מונה", "״מונה"),
        (11, 39, 10, 36, .text, "?", "?"),
        (12, 1, 11, 3, .text, "}", "}"),
        (13, 1, 12, 3, .keyword, "nonisolated", "אומאיזאלירט"),
        (13, 12, 12, 14, .text, "(", "("),
        (13, 13, 12, 15, .keyword, "unsafe", "אומזיכער"),
        (13, 19, 12, 23, .text, ")", ")"),
        (13, 21, 12, 25, .keyword, "var", "בייטל"),
        (13, 25, 12, 31, .name, "גלאבאל", "גלאבאל"),
        (13, 38, 12, 38, .text, "=", "="),
        (13, 40, 12, 40, .text, "1", "1"),
        (14, 1, 13, 3, .keyword, "nonisolated", "אומאיזאלירט"),
        (14, 12, 13, 14, .text, "(", "("),
        (14, 13, 13, 15, .keyword, "nonsending", "אומשיקנדיק"),
        (14, 23, 13, 25, .text, ")", ")"),
        (14, 25, 13, 27, .keyword, "func", "פונקציע"),
        (14, 30, 13, 35, .name, "טון", "טון"),
        (14, 36, 13, 38, .text, "(", "("),
        (14, 37, 13, 39, .text, ")", ")"),
        (14, 39, 13, 41, .keyword, "async", "אסינק"),
        (14, 45, 13, 47, .text, "{", "{"),
        (15, 1, 14, 3, .text, "}", "}"),
        (16, 1, 15, 3, .keyword, "private", "פריוואט"),
        (16, 8, 15, 10, .text, "(", "("),
        (16, 9, 15, 11, .name, "אנדערע", "אנדערע"),
        (16, 21, 15, 17, .text, ")", ")"),
        (16, 23, 15, 19, .keyword, "var", "בייטל"),
        (16, 27, 15, 25, .name, "שאד", "שאד"),
        (16, 34, 15, 29, .text, "=", "="),
        (16, 36, 15, 31, .text, "1", "1"),
        (17, 1, 16, 3, .keyword, "let", "לאז"),
        (17, 5, 16, 7, .name, "שטעל", "שטעל"),
        (17, 14, 16, 12, .text, "=", "="),
        (17, 16, 16, 14, .text, "1", "1"),
        (18, 1, 17, 3, .keyword, "let", "לאז"),
        (18, 5, 17, 7, .name, "זיכער", "זיכער"),
        (18, 16, 17, 13, .text, "=", "="),
        (18, 18, 17, 15, .name, "שטעל", "שטעל"),
        (19, 1, 18, 3, .name, "טון", "טון"),
        (19, 7, 18, 6, .text, "(", "("),
        (19, 8, 18, 7, .name, "שטעל", "שטעל"),
        (19, 16, 18, 11, .text, ")", ")"),
    ]

    static func detailsMap() -> SourceMap {
        SourceMap(gikhPath: detailsPath, entries: detailsRows.map { W04.entry($0) })
    }

    @Test func theDetailsFixtureHasExactlyTheExpectedMap() throws {
        let map = try Self.transpile(try Self.details(), path: Self.detailsPath).sourceMap
        #expect(map.entries.count == Self.detailsRows.count)
        #expect(map.entries.map { fp($0) } == Self.detailsRows.map { fp(W04.entry($0)) })
    }

    @Test func theDetailsOfDeclarationModifiersAreKeywordEntriesWithTheEnglishText() throws {
        let map = try Self.transpile(try Self.details(), path: Self.detailsPath).sourceMap
        let words = [
            ("set", try Self.y("set"), 5), ("safe", try Self.y("safe"), 1), ("unsafe", try Self.y("unsafe"), 2),
            ("nonsending", try Self.y("nonsending"), 1),
        ]
        for (english, yiddish, count) in words {
            let found = map.entries.filter {
                $0.kind == .keyword && W04.same($0.swiftText, english) && W04.same($0.gikhText, yiddish)
            }
            #expect(found.count == count, "\(english): \(found.count) keyword entries, expected \(count)")
            // The Yiddish word is not left behind as a name entry in a detail position (lines 3 to 14).
            let leftBehind = map.entries.filter {
                $0.kind == .name && W04.same($0.swiftText, yiddish) && (3...14).contains($0.swiftLine)
            }
            #expect(leftBehind.isEmpty, "\(english): the Yiddish word is still a name entry in a modifier detail")
        }
    }

    // MARK: 2. C→B

    @Test func theGoldenModeCGivesTheModeBFileBackByteForByteWithOnlyModuleAndFallbackEntries() throws {
        let keywords = try Self.table()
        // No module and no fallback entry exists in this file: the map is empty for C→B.
        let map = SourceMap(gikhPath: Self.detailsPath, entries: [])
        let back = try CToB.transpile(try Self.detailsExpected(), sourceMap: map, keywords: keywords)
        expectBytes(back, try Self.details(), "details: golden Mode C → Mode B")
    }

    @Test func theGoldenModeCGivesTheModeBFileBackWithTheFullMapAndThroughTheMapFile() throws {
        let keywords = try Self.table()
        let map = Self.detailsMap()
        let back = try CToB.transpile(try Self.detailsExpected(), sourceMap: map, keywords: keywords)
        expectBytes(back, try Self.details(), "details: golden Mode C and full map → Mode B")
        let parsed = try SourceMap.parse(map.serialized())
        let throughFile = try CToB.transpile(try Self.detailsExpected(), sourceMap: parsed, keywords: keywords)
        expectBytes(throughFile, try Self.details(), "details: through the serialized map")
    }

    @Test func bToCThenCToBGivesTheDetailsFixtureBackByteForByte() throws {
        let y = try Self.details()
        let modeC = try Self.transpile(y, path: Self.detailsPath)
        let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: try Self.table())
        expectBytes(back, y, "details: B→C→B")
    }

    // MARK: 3. Verify

    @Test func verifyReportsNothingOnTheDetailsFixture() throws {
        let problems = try Self.verifier().verify(try Self.details(), gikhPath: Self.detailsPath)
        #expect(problems.isEmpty, "problems: \(problems.map { $0.message })")
    }

    @Test func verifyReportsNothingOnEachGeneratedCase() throws {
        for c in Self.cases {
            let text = try Self.caseText(c)
            let problems = try Self.verifier().verify(text, gikhPath: "/fixtures/d.gikh")
            #expect(problems.isEmpty, "\(c.modifier)(\(c.detail)): \(problems.map { $0.message })")
        }
    }

    // MARK: 4. One declaration at a time

    struct Case: Sendable, CustomTestStringConvertible {
        let modifier: String
        let detail: String
        /// `struct`, `class` or `top`: where the declaration stands.
        let scope: String
        var testDescription: String { "\(modifier)(\(detail)) in \(scope)" }
    }

    static let cases: [Case] = [
        Case(modifier: "private", detail: "set", scope: "struct"),
        Case(modifier: "fileprivate", detail: "set", scope: "struct"),
        Case(modifier: "internal", detail: "set", scope: "struct"),
        Case(modifier: "public", detail: "set", scope: "struct"),
        Case(modifier: "package", detail: "set", scope: "struct"),
        Case(modifier: "open", detail: "set", scope: "class"),
        Case(modifier: "unowned", detail: "safe", scope: "class"),
        Case(modifier: "unowned", detail: "unsafe", scope: "class"),
        Case(modifier: "nonisolated", detail: "unsafe", scope: "top"),
    ]

    /// The Mode B lines of case `c` (the declaration is the last line of its scope; Mode B line
    /// numbers: scope header 1 and declaration 2, or the declaration alone as line 1 for `top`).
    static func lines(_ c: Case) throws -> [String] {
        let declaration = "\(try y(c.modifier))(\(try y(c.detail))) \(try y("var")) ערך = 1"
        switch c.scope {
        case "struct": return ["\(try y("struct")) ״מונה {", "    " + declaration, "}"]
        case "class": return ["\(try y("class")) ״מונה {", "    " + declaration, "}"]
        default: return [declaration]
        }
    }

    static func caseText(_ c: Case) throws -> String { modeB(try lines(c)) }

    /// The Mode C text of case `c`.
    static func caseModeC(_ c: Case, path: String) throws -> String {
        let declaration = "\(c.modifier)(\(c.detail)) var ערך = 1"
        switch c.scope {
        case "struct": return header(path) + "struct ״מונה {\n    \(declaration)\n}\n"
        case "class": return header(path) + "class ״מונה {\n    \(declaration)\n}\n"
        default: return header(path) + declaration + "\n"
        }
    }

    @Test(arguments: cases)
    func bToCWritesTheDetailInEnglish(c: Case) throws {
        let path = "/fixtures/d.gikh"
        let file = try Self.transpile(try Self.caseText(c), path: path)
        let expected = try Self.caseModeC(c, path: path)
        expectScalars(file.text, expected, "\(c.testDescription): Mode C text")
        #expect(Array(file.text.utf8) == Array(expected.utf8), "\(c.testDescription): Mode C UTF-8 bytes")
    }

    @Test(arguments: cases)
    func theSourceMapHasAKeywordEntryForTheDetailAtTheRightPositions(c: Case) throws {
        let map = try Self.transpile(try Self.caseText(c)).sourceMap
        // Mode B columns count scalars from 1: RLM, the indentation, RLI, then the code.
        // Mode C columns count UTF-8 bytes from 1 after the indentation (struct and class members: 4).
        let indent = c.scope == "top" ? 0 : 4
        let gikhLine = c.scope == "top" ? 1 : 2
        let swiftLine = gikhLine + 1
        let modifierY = try Self.y(c.modifier)
        let gikhColumn = 1 + indent + 1 + modifierY.unicodeScalars.count + 1 + 1
        let swiftColumn = indent + c.modifier.utf8.count + 1 + 1
        let want = W04.entry((swiftLine, swiftColumn, gikhLine, gikhColumn, .keyword, c.detail, try Self.y(c.detail)))
        #expect(
            map.entries.contains { fp($0) == fp(want) },
            "\(c.testDescription): no keyword entry \(fp(want)) in \(map.entries.map { fp($0) })")
        // The modifier itself keeps its entry, and the word after the detail's `)` moves left accordingly.
        #expect(
            Self.entries(map, line: swiftLine).contains { $0.kind == .keyword && W04.same($0.swiftText, c.modifier) },
            "\(c.testDescription): the modifier has no keyword entry")
        let varWant = Self.entries(map, line: swiftLine).first { $0.kind == .keyword && $0.swiftText == "var" }
        #expect(
            varWant?.swiftColumn == swiftColumn + c.detail.utf8.count + 1 + 1,
            "\(c.testDescription): var starts at Mode C column \(String(describing: varWant?.swiftColumn))")
    }

    @Test(arguments: cases)
    func cToBWritesTheYiddishDetailBack(c: Case) throws {
        let path = "/fixtures/d.gikh"
        let modeB = try Self.caseText(c)
        // From the Mode C a correct B→C writes, with an empty map (C→B uses module and fallback entries only).
        let back = try CToB.transpile(
            try Self.caseModeC(c, path: path), sourceMap: SourceMap(gikhPath: path, entries: []),
            keywords: try Self.table())
        expectBytes(back, modeB, "\(c.testDescription): Mode C → Mode B")
    }

    @Test(arguments: cases)
    func bToCToBIsByteExact(c: Case) throws {
        let modeB = try Self.caseText(c)
        expectBytes(try Self.fmt(modeB), modeB, "\(c.testDescription): the case is in fmt form")
        let modeC = try Self.transpile(modeB)
        let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: try Self.table())
        expectBytes(back, modeB, "\(c.testDescription): B→C→B")
    }

    // MARK: 5. What is not a detail stays as it is (guards)

    @Test func aDetailThatIsNotAKeywordRowsWordIsLeftAsWritten() throws {
        let b = Self.modeB(["\(try Self.y("private"))(אנדערע) \(try Self.y("var")) שאד = 1"])
        let file = try Self.transpile(b)
        expectScalars(file.text, Self.header("/fixtures/d.gikh") + "private(אנדערע) var שאד = 1\n", "unknown detail")
        #expect(Self.hasEntry(file.sourceMap, .name, "אנדערע", "אנדערע"), "the detail is a name entry")
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try Self.table())
        expectBytes(back, b, "unknown detail: B→C→B")
    }

    @Test func theWordOfADetailUsedAsAnOrdinaryNameIsStillAName() throws {
        let setY = try Self.y("set")
        let b = Self.modeB([
            "\(try Self.y("let")) \(setY) = 1",
            "\(try Self.y("let")) ס = \(setY)",
            "טון(\(setY))",
        ])
        let file = try Self.transpile(b)
        expectScalars(
            file.text, Self.header("/fixtures/d.gikh") + "let \(setY) = 1\nlet ס = \(setY)\nטון(\(setY))\n",
            "set as a name")
        #expect(!Self.hasEntry(file.sourceMap, .keyword, "set", setY), "no keyword entry: every occurrence is a name")
        #expect(file.sourceMap.entries.filter { $0.kind == .name && W04.same($0.swiftText, setY) }.count == 3)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try Self.table())
        expectBytes(back, b, "set as a name: B→C→B")
    }

    @Test func aMemberNamedLikeTheDetailKeepsItsNameWhileTheDetailBecomesEnglish() throws {
        let setY = try Self.y("set")
        let b = Self.modeB([
            "\(try Self.y("struct")) ״מונה {",
            "    \(try Self.y("private"))(\(setY)) \(try Self.y("var")) \(setY) = 1",
            "}",
        ])
        let file = try Self.transpile(b)
        expectScalars(
            file.text, Self.header("/fixtures/d.gikh") + "struct ״מונה {\n    private(set) var \(setY) = 1\n}\n",
            "member named like the detail")
        #expect(Self.hasEntry(file.sourceMap, .keyword, "set", setY), "the detail is a keyword entry")
        #expect(Self.hasEntry(file.sourceMap, .name, setY, setY), "the member name is a name entry")
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try Self.table())
        expectBytes(back, b, "member named like the detail: B→C→B")
    }

    @Test func aGetterAndSetterStayKeywordsInAccessorPosition() throws {
        let b = Self.modeB([
            "\(try Self.y("var")) ט: ״צאל {",
            "    \(try Self.y("get")) { 1 }",
            "    \(try Self.y("set")) { }",
            "}",
        ])
        let file = try Self.transpile(b)
        expectScalars(
            file.text, Self.header("/fixtures/d.gikh") + "var ט: ״צאל {\n    get { 1 }\n    set { }\n}\n", "accessors")
        #expect(Self.hasEntry(file.sourceMap, .keyword, "set", try Self.y("set")))
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try Self.table())
        expectBytes(back, b, "accessors: B→C→B")
    }

    @Test func aLatinSetUsedAsAMemberOrArgumentIsNotTouchedByTheRoundTrip() throws {
        let b = try Self.fmt(Self.modeB(["\(try Self.y("let")) ס = ע.set", "טון(set)"]))
        let file = try Self.transpile(b)
        expectScalars(file.text, Self.header("/fixtures/d.gikh") + "let ס = ע.set\nטון(set)\n", "Latin set")
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try Self.table())
        expectBytes(back, b, "Latin set: B→C→B")
        #expect(try Self.verifier().verify(b, gikhPath: "/fixtures/d.gikh").isEmpty, "Latin set outside a detail verifies")
    }

    @Test func aLatinDetailIsReportedByVerifyLikeAnyLatinKeyword() throws {
        // Assumption (fmt-and-verify §5.4, "a keyword typed in Latin"): C→B turns the English detail
        // of a declaration modifier into the Yiddish word, so a Mode B file that wrote `set` in Latin
        // inside `private( )` does not round-trip, and verify says so.
        let b = try Self.fmt(Self.modeB(["\(try Self.y("private"))(set) \(try Self.y("var")) שאד = 1"]))
        let problems = try Self.verifier().verify(b, gikhPath: "/fixtures/d.gikh")
        let changes = problems.compactMap { p -> (String, String)? in
            if case .roundTripChanges(let from, let to) = p.kind { return (from, to) }
            return nil
        }
        #expect(changes.count == 1, "problems: \(problems.map { $0.message })")
        if let change = changes.first {
            expectScalars(change.0, "set", "round-trip change from")
            expectScalars(change.1, try Self.y("set"), "round-trip change to")
        }
    }
}
