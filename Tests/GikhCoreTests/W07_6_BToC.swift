// W07.6 (second batch): dictionary 5 applied by B→C, its source-map entries and the C→B round
// trip. Plan: docs/w07-test-plan.md section 8.1 (with amendment 1). Fixtures: Tests/Fixtures/W07/
// w07-6.gikh, w07-6.expected, expected/manifest.yaml, macros-and-selectors.yaml; the keyword
// table of Tests/Fixtures/W03/lexicon.

import Testing
import GikhCore

@Suite struct W07_6_BToC {

    static let gikhPath = "/fixtures/w07-6.gikh"

    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try W03.table(),
            fallbacks: try FallbackTable(entries: []),
            bibliotek: try W07.expectedManifest(),   // ASSUMED: dictionary 2 (W07)
            macros: try W07.dictionary5())           // ASSUMED: dictionary 5 (W07)
    }

    static func transpile() throws -> ModeCFile {
        try BToC.transpile(try W07.text("w07-6.gikh"), gikhPath: gikhPath, dictionaries: try dictionaries())
    }

    /// The Mode C code lines: every line except W04's `#sourceLocation` directive lines.
    static func codeLines(_ text: String) -> [String] {
        W07.lines(text).filter { !scalars($0).starts(with: scalars("#sourceLocation(")) }
    }

    @Test func dictionariesTwoAndFiveMergeIntoOneStrictMap() throws {
        let entries = try W07.expectedManifest().dictionaryEntries + W07.dictionary5().map(\.entry)
        #expect(thrownError { try NameMap(entries: entries) } == nil)
    }

    @Test func bToCWritesTheExpectedModeCCodeLines() throws {
        let file = try Self.transpile()
        let got = Self.codeLines(file.text)
        let expected = W07.lines(try W07.text("w07-6.expected"))
        #expect(got.count == expected.count, "line count \(got.count)")
        for (index, pair) in zip(got, expected).enumerated() {
            expectScalars(pair.0, pair.1, "Mode C code line \(index + 1)")
        }
    }

    @Test func theModuleAndFallbackSourceMapEntriesAreExactlyTheSeven() throws {
        let file = try Self.transpile()
        let rows: [(Int, Int, Int, Int, SourceMapEntryKind, String, String)] = [
            (2, 8, 1, 9, .module, "_קיט", "\u{05F4}קיט"),
            (3, 2, 2, 2, .fallback, "Model", "\u{05F4}מאדעל"),
            (4, 6, 3, 6, .fallback, "Query", "\u{05F4}פראגע"),
            (4, 12, 3, 13, .fallback, "sort", "סארטיר"),
            (7, 11, 6, 10, .fallback, "Predicate", "\u{05F4}פרעדיקאט"),
            (7, 47, 6, 37, .fallback, "value", "ווערט"),
            (8, 31, 7, 25, .fallback, "load", "לאד"),
        ]
        let expected = rows.map {
            SourceMapEntry(
                kind: $0.4, swiftLine: $0.0, swiftColumn: $0.1, gikhLine: $0.2, gikhColumn: $0.3,
                swiftText: $0.5, gikhText: $0.6)
        }
        let got = file.sourceMap.entries.filter { $0.kind == .module || $0.kind == .fallback }
        #expect(got.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func cToBGivesBackTheModeBText() throws {
        let file = try Self.transpile()
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try W03.table())
        // The fixture has no bidi markers: compare after both texts went through fmt's annotator.
        let original = try ModeBFormatter.format(try W07.text("w07-6.gikh"), spellings: .none).text
        let roundTrip = try ModeBFormatter.format(back, spellings: .none).text
        expectScalars(roundTrip, original, "C→B of B→C")
        expectW07Bytes(roundTrip, original, "C→B of B→C")
    }
}
