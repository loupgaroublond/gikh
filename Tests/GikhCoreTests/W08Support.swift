// Shared helpers for the locked W08 tests (gikh scan, lexicon --add/--scan/--suggest, audit).
//
// Design rules (docs/w08-test-plan.md, section 0):
//  * Every expected output is compared as UTF-8 bytes (`expectTextBytes`), never with `String ==`
//    (canonical equivalence). Yiddish strings in Swift sources use literal Hebrew letters;
//    the maqaf and the gershayim are written `\u{05BE}` and `\u{05F4}` (never four hex digits
//    without braces: the agent file tools turn that form into the literal character).
//  * The tests read only `Tests/Fixtures/W08`: never the real `lexicon/`, `bibliotek/`, the SDK or
//    `.mode-a/`, and they never run `xcrun`.
//  * Dictionaries are loaded with the W07 loaders and the W02 loaders.

import CryptoKit
import Foundation
import Testing
import GikhCore

struct W08Failure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

/// U+05BE HEBREW PUNCTUATION MAQAF, as it appears in `גרויסע־אותיות`.
let maqaf = "\u{05BE}"
/// U+05F4 HEBREW PUNCTUATION GERSHAYIM.
let gershayim = "\u{05F4}"

enum W08 {
    /// `Tests/Fixtures/W08`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/W08")
        .standardizedFileURL

    static func fixtureURL(_ relative: String) -> URL {
        fixturesDirectory.appending(path: relative)
    }

    static func data(_ relative: String) throws -> Data {
        try Data(contentsOf: fixtureURL(relative))
    }

    /// A fixture file read as UTF-8, byte for byte, without any processing.
    static func text(_ relative: String) throws -> String {
        let data = try data(relative)
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W08Failure("fixture \(relative) is not valid UTF-8")
        }
        return text
    }

    /// A fixture file as a `SourceText` labelled with its bare file name.
    static func source(_ relative: String) throws -> SourceText {
        SourceText(text: try text(relative), file: fixtureURL(relative).lastPathComponent)
    }

    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func bytes(_ s: String) -> [UInt8] { Array(s.utf8) }

    /// File names sorted by Unicode scalars.
    static func sortedByScalars(_ names: [String]) -> [String] {
        names.sorted { Array($0.unicodeScalars.map(\.value)).lexicographicallyPrecedes($1.unicodeScalars.map(\.value)) }
    }

    // MARK: Symbol graphs, dumps, dictionaries

    /// The symbol graphs of `scan/symbolgraphs` or `audit/symbolgraphs`, sorted by file name.
    static func graphTable(_ directory: String) throws -> SymbolGraphTable {
        let names = try FileManager.default.contentsOfDirectory(atPath: fixtureURL("\(directory)/symbolgraphs").path)
            .filter { $0.hasSuffix(".symbols.json") }
        let sources = try sortedByScalars(names).map { try source("\(directory)/symbolgraphs/\($0)") }
        return try SymbolGraphTable(graphs: sources)
    }

    static func config(_ directory: String) throws -> BibliotekConfig {
        try BibliotekConfig.load(try source("\(directory)/config.yaml"))
    }

    static func manifest(_ directory: String) throws -> BibliotekManifest {
        try BibliotekManifest.load(try source("\(directory)/manifest.yaml"))
    }

    static func macros(_ directory: String) throws -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(try source("\(directory)/macros-and-selectors.yaml"))
    }

    static func lexicon(_ directory: String) throws -> Lexicon {
        try Lexicon.load(
            canonical: try source("\(directory)/canonical.yaml"),
            suggested: try source("\(directory)/suggested.yaml"),
            candidates: try source("\(directory)/candidates.yaml"))
    }

    static func scanDictionaries() throws -> ScanDictionaries {
        ScanDictionaries(
            config: try config("scan"), manifest: try manifest("scan"), macros: try macros("scan"),
            lexicon: try lexicon("scan/lexicon"))
    }

    // MARK: Resolution of the NoteTool dump (TL §3.3)

    /// A project file: a relative path none of whose components starts with `.`.
    static func isProjectFile(_ path: String) -> Bool {
        if path.hasPrefix("/") { return false }
        return !path.split(separator: "/", omittingEmptySubsequences: false).contains { $0.hasPrefix(".") }
    }

    static func noteToolOccurrences() throws -> [IndexOccurrence] {
        try IndexDump.parse(try text("scan/index-dump.tsv"))
    }

    /// The USRs the project declares plus every USR with the project-module prefix
    /// (`s:8NoteTool…`), relation USRs included (TL §3.3, "Project symbols").
    static func excludedUSRs(_ occurrences: [IndexOccurrence]) -> Set<String> {
        var excluded = IndexResolution.declaredUSRs(in: occurrences, isProjectFile: isProjectFile)
        let prefixes = Set(occurrences.filter { isProjectFile($0.file) }.map { "s:\($0.module.utf8.count)\($0.module)" })
        for occurrence in occurrences {
            for usr in [occurrence.usr] + occurrence.relations.map(\.usr) {
                if prefixes.contains(where: { usr.hasPrefix($0) }) { excluded.insert(usr) }
            }
        }
        return excluded
    }

    static func noteToolSymbols() throws -> [ResolvedSymbol] {
        let occurrences = try noteToolOccurrences()
        return IndexResolution.resolve(
            occurrences: occurrences, isProjectFile: isProjectFile,
            excludedUSRs: excludedUSRs(occurrences), table: try graphTable("scan"),
            config: try config("scan"))
    }

    static func noteToolReport(label: String = "NoteTool") throws -> ScanReport {
        ScanReport.build(
            label: label, resolution: SymbolResolution(precision: .index, symbols: try noteToolSymbols()),
            dictionaries: try scanDictionaries())
    }

    static let noteToolSourceLabel = "Sources/NoteTool/NoteTool.swift"

    /// "namespace signature kind uses" for every row of a table golden, in file order.
    static func tableRows(_ table: String) -> [String] {
        var rows: [String] = []
        for line in table.split(separator: "\n", omittingEmptySubsequences: true) {
            let tokens = line.split(separator: " ", omittingEmptySubsequences: true)
            guard tokens.count >= 5, tokens[0] == "covered" || tokens[0] == "untranslated" else { continue }
            rows.append("\(tokens[1]) \(tokens[2]) \(tokens[3]) \(tokens[4])")
        }
        return rows
    }

    static func row(of symbol: ResolvedSymbol) -> String {
        "\(symbol.namespace.path) \(symbol.english.text) \(symbol.kind.rawValue) \(symbol.uses.count)"
    }
}

/// Exact comparison of two texts as UTF-8 bytes; on a difference, names the first differing line.
func expectTextBytes(
    _ actual: String, _ expected: String, _ context: String = "",
    sourceLocation: Testing.SourceLocation = #_sourceLocation
) {
    let a = Array(actual.utf8)
    let e = Array(expected.utf8)
    if a == e { return }
    let actualLines = actual.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    let expectedLines = expected.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    var detail = "lengths \(a.count) / \(e.count) bytes"
    for index in 0..<max(actualLines.count, expectedLines.count) {
        let x = index < actualLines.count ? actualLines[index] : "<missing>"
        let y = index < expectedLines.count ? expectedLines[index] : "<missing>"
        if Array(x.utf8) != Array(y.utf8) {
            detail += "; first difference at line \(index + 1): got «\(x)», expected «\(y)»"
            break
        }
    }
    #expect(Bool(false), "\(context) bytes differ: \(detail)", sourceLocation: sourceLocation)
}
