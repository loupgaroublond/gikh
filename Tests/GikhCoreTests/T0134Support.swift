// Shared helpers for the task 0134 tests (the must-fix findings 1 to 3 of the W09 B→C review,
// evidence/W09/btoc-review.md, D-0098) and for the first point of task 0135 (finding 4). Report and
// rules: evidence/W09/0134-tests-report.md.
//
// Fixtures: Tests/Fixtures/T0134/. The dictionaries are W09's (its fixture manifest, dictionary 5
// and keyword table) plus the placeholder row ווילאנג (`while`), as T0104 has it. Every word is a
// placeholder. Yiddish is compared by scalars (`expectScalars`, `fp`), never with `String ==`.
//
// The facts of a target always go through the facts file here (`TargetFacts.parse(scan.text)`),
// as in a build: what the per-file conversion needs must survive the file the plugin writes.

import Foundation
import Testing
import GikhCore

enum T0134 {
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0134")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(data: data, encoding: .utf8) else {
            throw W09Failure("\(relative) is not valid UTF-8")
        }
        return text
    }

    static func keywords() throws -> KeywordTable {
        try KeywordTable(
            rows: try W09.keywords().rows + [KeywordRow(english: "while", yiddish: "ווילאנג", tier: .suggested)])
    }

    /// W09's dictionaries with the keyword table above and no target facts.
    static func dictionaries(fallbacks: FallbackTable? = nil) throws -> ModeCDictionaries {
        var dictionaries = try W09.dictionaries(fallbacks: fallbacks)
        dictionaries.keywords = try keywords()
        return dictionaries
    }

    /// The facts of the target made of `files` (paths under Tests/Fixtures/T0134/), in that order,
    /// written to the facts file and read back.
    static func facts(_ files: [String], dictionaries: ModeCDictionaries? = nil) throws -> TargetFacts {
        let scanned = try TargetFacts.scan(
            try files.map { (path: "/fixtures/\($0)", text: try text($0)) },
            dictionaries: try dictionaries ?? T0134.dictionaries())
        return try TargetFacts.parse(scanned.text)
    }

    /// B→C of the Mode B text `modeB` with the facts given.
    static func transpile(text modeB: String, facts: TargetFacts, fallbacks: FallbackTable? = nil) throws -> ModeCFile {
        var dictionaries = try T0134.dictionaries(fallbacks: fallbacks)
        dictionaries.targetFacts = facts
        return try BToC.transpile(modeB, gikhPath: W09.gikhPath, dictionaries: dictionaries)
    }

    /// B→C of the fixture `file` as a file of the target `target` (which should list it).
    static func transpile(_ file: String, in target: [String]) throws -> ModeCFile {
        try transpile(text: try text(file), facts: try facts(target))
    }

    /// The map's `fallback` entries as `<Mode B line> <English>`, in order.
    static func fallbacks(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.kind == .fallback }.map { "\($0.gikhLine) \($0.swiftText)" }
    }

    /// The Mode B lines of the tokens B→C inserted (an empty `gikhText`), with their text.
    static func inserted(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.gikhText.isEmpty }.map { "\($0.gikhLine) \(fp($0.swiftText))" }
    }

    /// The source-map invariants, and C→B of B→C gives the Mode B text back byte for byte.
    static func expectSound(
        _ file: ModeCFile, _ modeB: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        W09.expectMapInvariants(file, modeB, sourceLocation: sourceLocation)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try keywords())
        let original = try ModeBFormatter.format(modeB, spellings: .none).text
        expectScalars(back, original, "C→B of B→C", sourceLocation: sourceLocation)
        #expect(Array(back.utf8) == Array(original.utf8), "C→B of B→C: bytes", sourceLocation: sourceLocation)
    }

    /// Expects the code line `number` (1-based, Mode B numbering) of `file` to be `expected`.
    static func expectLine(
        _ file: ModeCFile, _ number: Int, _ expected: String, _ context: String = "",
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let code = W09.codeLines(file)
        guard number >= 1, number <= code.count else {
            Issue.record("no code line \(number) (\(code.count) lines) \(context)", sourceLocation: sourceLocation)
            return
        }
        expectScalars(code[number - 1], expected, "line \(number) \(context)", sourceLocation: sourceLocation)
    }
}
