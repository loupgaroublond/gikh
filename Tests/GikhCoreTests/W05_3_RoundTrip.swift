// W05.3: B→C→B reproduces fmt output byte for byte, raw bytes, nothing stripped.
// Plan: docs/w05-test-plan.md section 4 (1–4 the round-trip corpus, 5 header, 6 map mismatch,
// 7 Latin keywords). Needs W04's `BToC.transpile` and W05's `CToB.transpile`. The round-trip
// corpus is every `.expected` of Tests/Fixtures/W05/{fmt,w04-corpus,showcase} (27 texts).
// Every comparison is `Array(a.utf8) == Array(b.utf8)`; nothing is removed from either side.

import Testing
import GikhCore

@Suite struct W05_3_RoundTrip {

    // MARK: 1–3. The round trip, three ways

    @Test(arguments: W05.expectedFiles)
    func bToCThenCToBGivesTheFmtOutputBackByteForByte(file: String) throws {
        let y = try W05.fixture(file)
        let path = W05.gikhPath(file)
        let keywords = try W05.keywords()
        let modeC = try BToC.transpile(y, gikhPath: path, dictionaries: try W05.dictionaries())

        // 1. With the map B→C returned.
        let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
        expectBytes(back, y, "\(file): B→C→B with the map")

        // 2. Through the map file.
        let parsed = try SourceMap.parse(modeC.sourceMap.serialized())
        let backThroughFile = try CToB.transpile(modeC.text, sourceMap: parsed, keywords: keywords)
        expectBytes(backThroughFile, y, "\(file): B→C→B through the serialized map")

        // 3. Only module and fallback entries.
        let filtered = SourceMap(
            gikhPath: path,
            entries: modeC.sourceMap.entries.filter { $0.kind == .module || $0.kind == .fallback })
        let backFiltered = try CToB.transpile(modeC.text, sourceMap: filtered, keywords: keywords)
        expectBytes(backFiltered, y, "\(file): B→C→B with only module and fallback entries")
    }

    @Test func theRoundTripCorpusHasTwentySevenTexts() {
        #expect(W05.expectedFiles.count == 27)
    }

    // MARK: 4. The restoring path is exercised

    @Test(arguments: [("modules", SourceMapEntryKind.module, 6), ("fallback", SourceMapEntryKind.fallback, 7)])
    func theFilteredMapIsNotEmpty(name: String, kind: SourceMapEntryKind, count: Int) throws {
        let file = "w04-corpus/\(name).expected"
        let modeC = try BToC.transpile(
            try W05.fixture(file), gikhPath: W05.gikhPath(file), dictionaries: try W05.dictionaries())
        let entries = modeC.sourceMap.entries
        #expect(entries.filter { $0.kind == kind }.count == count, "\(name): \(kind.rawValue) entries")
        #expect(entries.contains { $0.kind == .module || $0.kind == .fallback }, "\(name): filtered map is empty")
    }

    // MARK: 5. Header

    @Test func aTextWithoutTheHeaderIsRefused() throws {
        let keywords = try W05.keywords()
        expectCToBError(.headerMismatch) {
            try CToB.transpile("let a = 1\n", sourceMap: SourceMap(gikhPath: "/x.gikh", entries: []), keywords: keywords)
        }
    }

    @Test func aHeaderNamingAnotherFileIsRefused() throws {
        let keywords = try W05.keywords()
        let text = "#sourceLocation(file: \"/y.gikh\", line: 1)\nlet a = 1\n"
        expectCToBError(.headerMismatch) {
            try CToB.transpile(text, sourceMap: SourceMap(gikhPath: "/x.gikh", entries: []), keywords: keywords)
        }
    }

    // MARK: 6. Map mismatch

    @Test func aModuleEntryThatDoesNotMatchTheTextIsRefused() throws {
        let file = "w04-corpus/modules.expected"
        let modeC = try BToC.transpile(
            try W05.fixture(file), gikhPath: W05.gikhPath(file), dictionaries: try W05.dictionaries())
        var entries = modeC.sourceMap.entries
        guard let index = entries.firstIndex(where: { $0.kind == .module }) else {
            Issue.record("modules: no module entry")
            return
        }
        entries[index].swiftText = "_\u{05E0}\u{05D9}\u{05D8}"
        #expect(scalars(entries[index].swiftText) == scalars("_ניט"))
        let changed = entries[index]
        let map = SourceMap(gikhPath: modeC.sourceMap.gikhPath, entries: entries)
        let keywords = try W05.keywords()
        expectCToBError(.sourceMapMismatch(changed)) {
            try CToB.transpile(modeC.text, sourceMap: map, keywords: keywords)
        }
    }

    // MARK: 7. Latin keywords are not recoverable (FV §5.4)

    @Test func aLatinKeywordComesBackInYiddish() throws {
        let input = try W05.fixture("verify/latin-keyword.gikh")
        let path = "/fixtures/latin-keyword.gikh"
        let modeC = try BToC.transpile(input, gikhPath: path, dictionaries: try W05.dictionaries())
        let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: try W05.keywords())
        let expectedFirstLine = try W05.decode("⟨RLM⟩⟨RLI⟩פונקציע ה() {}⟨PDI⟩")
        expectBytes(W05.firstLine(back), expectedFirstLine, "latin-keyword: first line after B→C→B")
        #expect(Array(back.utf8).count > Array(expectedFirstLine.utf8).count, "latin-keyword: the first line has no line end")
        #expect(Array(back.utf8) != Array(input.utf8), "latin-keyword: B→C→B gave the input back")
    }
}
