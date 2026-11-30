// Shared helpers for the task 0104 tests: B→C's `override` and `enum-case-pattern` fallback contexts
// (tasks 0093, 0094) and, held until its API exists, the `variadic` fallback (task 0095).
// Report and rules: evidence/W04/0104-tests-report.md.
//
// Fixtures: Tests/Fixtures/T0104/ (a small manifest, a Mode B file and its expected Mode C code
// lines per context). The keyword table is W03's fixture table plus two placeholder keywords that
// W03's lexicon does not have: איבערשרייב (`override`), פארלאנגט (`required`) and ווילאנג (`while`).
// Yiddish is compared by scalars (`expectScalars`, `fp`), never with `String ==`.

import Foundation
import Testing
import GikhCore

struct T0104Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

enum T0104 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0104")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw T0104Failure("\(relative) is not valid UTF-8")
        }
        return text
    }

    /// The fixture manifest (dictionary 2 with the three fallback contexts).
    static func manifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(SourceText(text: try text("manifest.yaml"), file: "manifest.yaml"))
    }

    /// W03's fixture keyword table plus `override`, `required` and `while`.
    static func keywords() throws -> KeywordTable {
        let extra = [
            "  - {yiddish: איבערשרייב, english: override, keyword: true, note: placeholder}",
            "  - {yiddish: פארלאנגט, english: required, keyword: true, note: placeholder}",
            "  - {yiddish: ווילאנג, english: while, keyword: true, note: placeholder}",
        ].map { $0 + "\n" }.joined()
        var canonical = try W03.lexiconText("canonical.yaml")
        if !canonical.hasSuffix("\n") { canonical += "\n" }
        return try W03.build(try W03.lexicon(canonical: canonical + extra)).table
    }

    static func dictionaries(manifest: BibliotekManifest? = nil) throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try keywords(), fallbacks: try FallbackTable(entries: []),
            bibliotek: try manifest ?? T0104.manifest())
    }

    static let gikhPath = "/fixtures/t0104.gikh"

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try BToC.transpile(modeB, gikhPath: gikhPath, dictionaries: try dictionaries ?? T0104.dictionaries())
    }

    /// The lines of `text` without their `\n`; a text ending in `\n` has no empty last line.
    static func lines(_ text: String) -> [String] {
        var result = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if result.last == "" { result.removeLast() }
        return result
    }

    /// The Mode C code lines: every line but the `#sourceLocation` directive.
    static func codeLines(_ text: String) -> [String] {
        lines(text).filter { !scalars($0).starts(with: scalars("#sourceLocation(")) }
    }

    /// Expects Mode C's code lines to be exactly `expected`'s lines, scalar for scalar.
    static func expectCodeLines(
        _ file: ModeCFile, _ expected: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let got = codeLines(file.text)
        let want = lines(expected)
        #expect(got.count == want.count, "line count \(got.count), expected \(want.count)", sourceLocation: sourceLocation)
        for (index, pair) in zip(got, want).enumerated() {
            expectScalars(pair.0, pair.1, "Mode C code line \(index + 1)", sourceLocation: sourceLocation)
        }
    }

    /// The source map's `fallback` entries as (Mode C line, Mode C column, Mode B line, Mode B
    /// column, Mode C text, Mode B text), rendered with fingerprints.
    static func fallbackRows(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.kind == .fallback }.map {
            "\($0.swiftLine):\($0.swiftColumn) \($0.gikhLine):\($0.gikhColumn) \(fp($0.swiftText)) \(fp($0.gikhText))"
        }
    }

    static func row(_ swiftLine: Int, _ swiftColumn: Int, _ gikhLine: Int, _ gikhColumn: Int, _ swift: String, _ gikh: String)
        -> String
    {
        "\(swiftLine):\(swiftColumn) \(gikhLine):\(gikhColumn) \(fp(swift)) \(fp(gikh))"
    }

    /// C→B of B→C gives back the Mode B text. The fixtures have no bidi markers, so both texts are
    /// first put through fmt's annotator (as W07_6 does).
    static func expectRoundTrip(
        _ modeB: String, dictionaries: ModeCDictionaries? = nil, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let file = try transpile(modeB, dictionaries: dictionaries)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try keywords())
        let original = try ModeBFormatter.format(modeB, spellings: .none).text
        let roundTrip = try ModeBFormatter.format(back, spellings: .none).text
        expectScalars(roundTrip, original, "C→B of B→C", sourceLocation: sourceLocation)
    }
}
