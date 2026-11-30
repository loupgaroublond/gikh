// Shared helpers for the W09 B→C tests (docs/w09-test-plan.md §2.3, items P7–P12): the suites
// W09_1 … W09_5 here, and the held suites under Tests/Fixtures/W09/held/. Report and rules:
// evidence/W09/btoc-tests-report.md.
//
// Fixtures: Tests/Fixtures/W09/ (a small manifest, a dictionary 5 with the four sections W09 adds,
// Mode B files and their expected Mode C code lines). The keyword table is W03's fixture table (which
// has ״זיך `Self` and וועט־שטעל `willSet`) plus three placeholder rows W03 does not have:
// נאכן־שטעל (`didSet`), אינדעקסירונג (`subscript`), איבערשרייב (`override`). Every word is a
// placeholder.
// Yiddish is compared by scalars (`expectScalars`, `fp`), never with `String ==`.

import Foundation
import Testing
import GikhCore

struct W09Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

enum W09 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W09")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw W09Failure("\(relative) is not valid UTF-8")
        }
        return text
    }

    /// The fixture manifest (dictionary 2), `Tests/Fixtures/W09/manifest.yaml`. It loads with
    /// today's reader.
    static func manifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(SourceText(text: try text("manifest.yaml"), file: "manifest.yaml"))
    }

    /// The same manifest with the protocols' parents recorded (Q9: `parents:` on the type entries
    /// of `Kit.AsyncCommand` and `Kit.Command`), `Tests/Fixtures/W09/manifest-refinement.yaml`. It
    /// is byte for byte the text the manifest writer must produce for it.
    static func refinementManifestText() throws -> String { try text("manifest-refinement.yaml") }

    static func refinementManifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(SourceText(text: try refinementManifestText(), file: "manifest-refinement.yaml"))
    }

    /// The fixture dictionary 5, `Tests/Fixtures/W09/dictionary5.yaml`.
    static func dictionary5() throws -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(SourceText(text: try text("dictionary5.yaml"), file: "dictionary5.yaml"))
    }

    /// W03's fixture keyword table plus the three placeholder rows named at the top of this file.
    static func keywords() throws -> KeywordTable {
        let extra: [(String, String)] = [
            ("didSet", "נאכן\u{05BE}שטעל"),
            ("subscript", "אינדעקסירונג"),
            ("override", "איבערשרייב"),
        ]
        return try KeywordTable(
            rows: try W03.table().rows + extra.map { KeywordRow(english: $0.0, yiddish: $0.1, tier: .suggested) })
    }

    /// The dictionaries as the commands build them (`CompiledBibliotek.modeCDictionaries`): the
    /// requirement fallbacks derived from the manifest as the fallback table, the manifest as
    /// dictionary 2, and dictionary 5. Any part may be replaced.
    static func dictionaries(
        manifest: BibliotekManifest? = nil, macros: [MacroSelectorDictionary.Entry]? = nil,
        fallbacks: FallbackTable? = nil
    ) throws -> ModeCDictionaries {
        let manifest = try manifest ?? W09.manifest()
        return ModeCDictionaries(
            keywords: try keywords(),
            fallbacks: try fallbacks ?? FallbackTable(entries: manifest.requirementFallbacks),
            bibliotek: manifest,
            macros: try macros ?? dictionary5())
    }

    /// The dictionaries without the four new dictionary-5 sections: what today's loader reads.
    static func dictionariesWithoutNewSections() throws -> ModeCDictionaries {
        try dictionaries(macros: [])
    }

    static let gikhPath = "/fixtures/w09.gikh"

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try BToC.transpile(modeB, gikhPath: gikhPath, dictionaries: try dictionaries ?? W09.dictionaries())
    }

    /// The lines of `text` without their `\n`; a text ending in `\n` has no empty last line.
    static func lines(_ text: String) -> [String] {
        var result = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if result.last == "" { result.removeLast() }
        return result
    }

    /// The Mode C code lines: every line but the first (the `#sourceLocation` directive).
    static func codeLines(_ file: ModeCFile) -> [String] {
        let all = lines(file.text)
        guard let first = all.first, scalars(first).starts(with: scalars("#sourceLocation(")) else { return all }
        return Array(all.dropFirst())
    }

    /// Expects Mode C's code lines to be exactly `expected`'s lines, scalar for scalar.
    static func expectCodeLines(
        _ file: ModeCFile, _ expected: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let got = codeLines(file)
        let want = lines(expected)
        #expect(got.count == want.count, "line count \(got.count), expected \(want.count)", sourceLocation: sourceLocation)
        for (index, pair) in zip(got, want).enumerated() {
            expectScalars(pair.0, pair.1, "Mode C code line \(index + 1)", sourceLocation: sourceLocation)
        }
    }

    /// B→C of `modeB` must leave it as it is apart from the keywords: Mode C equals the Mode B
    /// text with every keyword written in English, i.e. no `fallback` entry and no inserted token.
    static func expectNoRewrite(
        _ file: ModeCFile, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(fallbackRows(file) == [], "fallback entries", sourceLocation: sourceLocation)
        #expect(insertedRows(file) == [], "inserted tokens", sourceLocation: sourceLocation)
    }

    /// A source-map entry rendered as `kind swiftLine:swiftColumn gikhLine:gikhColumn «swift» «gikh»`.
    static func render(_ e: SourceMapEntry) -> String {
        "\(e.kind.rawValue) \(e.swiftLine):\(e.swiftColumn) \(e.gikhLine):\(e.gikhColumn) \(fp(e.swiftText)) \(fp(e.gikhText))"
    }

    static func row(
        _ kind: SourceMapEntryKind, _ swiftLine: Int, _ swiftColumn: Int, _ gikhLine: Int, _ gikhColumn: Int,
        _ swift: String, _ gikh: String
    ) -> String {
        render(SourceMapEntry(
            kind: kind, swiftLine: swiftLine, swiftColumn: swiftColumn, gikhLine: gikhLine, gikhColumn: gikhColumn,
            swiftText: swift, gikhText: gikh))
    }

    /// The map's `fallback` entries, rendered.
    static func fallbackRows(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.kind == .fallback }.map(render)
    }

    /// The map's entries for tokens B→C inserted (an empty `gikhText`), rendered.
    static func insertedRows(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.gikhText.isEmpty }.map(render)
    }

    /// C→B of B→C gives back the Mode B text, byte for byte after fmt's annotator (the fixtures
    /// have no bidi markers, so both texts are first put through it, as W07_6 and T0104 do).
    static func expectRoundTrip(
        _ modeB: String, dictionaries: ModeCDictionaries? = nil,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let file = try transpile(modeB, dictionaries: dictionaries)
        try expectRoundTrip(file, modeB, sourceLocation: sourceLocation)
    }

    static func expectRoundTrip(
        _ file: ModeCFile, _ modeB: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try keywords())
        let original = try ModeBFormatter.format(modeB, spellings: .none).text
        expectScalars(back, original, "C→B of B→C", sourceLocation: sourceLocation)
        #expect(Array(back.utf8) == Array(original.utf8), "C→B of B→C: bytes", sourceLocation: sourceLocation)
    }

    /// The general source-map invariants of docs/b-to-c.md §5.1, as W09 extends them: entries in
    /// Mode C order without overlap; every `swiftText` is the Mode C text at its position; every
    /// `gikhText` is the Mode B text at its position (an empty one marks an inserted token, found
    /// trivially); Mode C line = Mode B line + 1; removing every entry's text leaves only
    /// whitespace and line ends (after the directive line).
    static func expectMapInvariants(
        _ file: ModeCFile, _ modeB: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let cLines = lines(file.text).map { Array($0.utf8) }
        let bLines = lines(modeB).map { Array($0.unicodeScalars) }
        var covered: [[Bool]] = cLines.map { [Bool](repeating: false, count: $0.count) }
        var previous: (Int, Int, Int)? = nil  // line, start column, end column (exclusive) in bytes
        for entry in file.sourceMap.entries {
            let what = render(entry)
            #expect(!entry.swiftText.isEmpty, "\(what): empty swiftText", sourceLocation: sourceLocation)
            #expect(entry.swiftLine == entry.gikhLine + 1, "\(what): line", sourceLocation: sourceLocation)
            let swift = Array(entry.swiftText.utf8)
            let li = entry.swiftLine - 1
            let start = entry.swiftColumn - 1
            if li < cLines.count, start + swift.count <= cLines[li].count, !entry.swiftText.contains("\n") {
                #expect(Array(cLines[li][start..<(start + swift.count)]) == swift, "\(what): swiftText not in Mode C",
                        sourceLocation: sourceLocation)
                for i in start..<(start + swift.count) { covered[li][i] = true }
                if let (pl, _, pe) = previous, pl == entry.swiftLine {
                    #expect(pe <= start, "\(what): overlaps the previous entry", sourceLocation: sourceLocation)
                }
                previous = (entry.swiftLine, start, start + swift.count)
            } else if !entry.swiftText.contains("\n") {
                Issue.record("\(what): position outside Mode C", sourceLocation: sourceLocation)
            }
            let gikh = Array(entry.gikhText.unicodeScalars)
            let bi = entry.gikhLine - 1
            let bStart = entry.gikhColumn - 1
            if bi < bLines.count, bStart + gikh.count <= bLines[bi].count {
                #expect(Array(bLines[bi][bStart..<(bStart + gikh.count)]) == gikh, "\(what): gikhText not in Mode B",
                        sourceLocation: sourceLocation)
            } else if !entry.gikhText.contains("\n") {
                // An inserted token at the end of a line has the column just past its last scalar.
                #expect(gikh.isEmpty && bi < bLines.count && bStart == bLines[bi].count,
                        "\(what): position outside Mode B", sourceLocation: sourceLocation)
            }
        }
        for (li, line) in cLines.enumerated() where li > 0 {
            for (i, byte) in line.enumerated() where !covered[li][i] {
                #expect(byte == 0x20 || byte == 0x09, "Mode C line \(li + 1) byte \(i + 1) is not covered by an entry",
                        sourceLocation: sourceLocation)
            }
        }
    }
}
