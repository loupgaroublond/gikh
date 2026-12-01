// Shared helpers for the task 0130 tests (finding F2 of evidence/W09/checks-report.md §5: `gikh
// scan` reports a program's own extension member of a framework type as a framework symbol).
// Suites are named `T0130_…` so they can be run with `swift test --filter '\.T0130_'`.
//
// The fixture, Tests/Fixtures/T0130:
//   OwnExt/Sources/OwnExt/Extensions.swift   own extensions of Array, Array where Element ==
//                                            Double, Collection, Sequence and String
//   OwnExt/Sources/OwnExt/Use.swift          their uses, beside framework members of the same types
//   OwnExt/Sources/OwnExt/SameFile.swift     own extensions of Dictionary used in the same file
//   index-dump.tsv                           `gikh scan OwnExt --built … --dump-index` of a store
//                                            with one unit per file (`swiftc -c`, Swift 6.4.2)
//   symbolgraphs/Swift.symbols.json          the Swift graph cut down to the USRs of the dump
//   expected.table.txt, expected.yaml, expected-empty-selection.diff   the three formats
//
// The store of the dump is complete: it holds a unit for each of the three files, so every own
// extension member has a declaration occurrence in a project file. (F2 arose with a store that
// held one file's unit only; `gikh scan` now refuses such a store, D-0103: T0130_5, T0130_6.)
//
// Rules, as for the locked W08 tests: texts are compared as UTF-8 bytes; fixtures are read only
// from Tests/Fixtures/T0130 and Tests/Fixtures/W08 (configuration and dictionaries).

import Foundation
import Testing
import GikhCore

enum T0130 {
    /// `Tests/Fixtures/T0130`, located from this file.
    static let fixturesDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../Fixtures/T0130")
        .standardizedFileURL

    static func text(_ relative: String) throws -> String {
        let data = try Data(contentsOf: fixturesDirectory.appending(path: relative))
        guard let text = String(validating: data, as: UTF8.self) else {
            throw W08Failure("Tests/Fixtures/T0130/\(relative) is not UTF-8")
        }
        return text
    }

    static let extensionsFile = "Sources/OwnExt/Extensions.swift"
    static let useFile = "Sources/OwnExt/Use.swift"
    static let sameFile = "Sources/OwnExt/SameFile.swift"

    /// Every occurrence of the three files.
    static func completeStore() throws -> [IndexOccurrence] {
        try IndexDump.parse(try text("index-dump.tsv"))
    }

    static func table() throws -> SymbolGraphTable {
        try SymbolGraphTable(graphs: [
            SourceText(text: try text("symbolgraphs/Swift.symbols.json"), file: "Swift.symbols.json")
        ])
    }

    /// What `gikh scan --built` does with a store (Sources/gikh/ToolingCommands.swift): the
    /// project symbols are `IndexResolution.projectUSRs`, the rest is `IndexResolution.resolve`.
    static func resolve(_ occurrences: [IndexOccurrence], table: SymbolGraphTable? = nil) throws -> [ResolvedSymbol] {
        IndexResolution.resolve(
            occurrences: occurrences, isProjectFile: W08.isProjectFile,
            excludedUSRs: IndexResolution.projectUSRs(in: occurrences, isProjectFile: W08.isProjectFile),
            table: try table ?? Self.table(), config: try W08.config("scan"))
    }

    static func report(_ occurrences: [IndexOccurrence]) throws -> ScanReport {
        ScanReport.build(
            label: "OwnExt", resolution: SymbolResolution(precision: .index, symbols: try resolve(occurrences)),
            dictionaries: try W08.scanDictionaries())
    }

    /// `namespace signature kind`.
    static func row(_ symbol: ResolvedSymbol) -> String {
        "\(symbol.namespace.path) \(symbol.english.text) \(symbol.kind.rawValue)"
    }

    /// `namespace signature kind @file:line,file:line`.
    static func rowWithUses(_ symbol: ResolvedSymbol) -> String {
        row(symbol) + " @" + symbol.uses.map { "\($0.file):\($0.line)" }.joined(separator: ",")
    }

    /// The rows of the syntactic scan of `sources`.
    static func syntacticRows(_ sources: [SourceText]) throws -> Set<String> {
        Set(try SyntacticResolution(sources: sources).resolve().symbols.map(row))
    }

    static func syntacticRows(_ text: String) throws -> Set<String> {
        try syntacticRows([SourceText(text: text, file: "Sources/App/g.swift")])
    }

    /// The three fixture sources, labelled as the dump labels them.
    static func fixtureSources() throws -> [SourceText] {
        try [extensionsFile, sameFile, useFile].map { SourceText(text: try text("OwnExt/" + $0), file: $0) }
    }
}

/// One own extension member used in the fixture: its signature as the index names it, and the
/// file and line of a use.
struct T0130OwnMember: Sendable, CustomTestStringConvertible {
    let what: String
    let signature: String
    let file: String
    let line: Int
    var testDescription: String { "\(what): \(signature) at \(file):\(line)" }

    /// The own members used in Use.swift (declared in Extensions.swift).
    static let inUseFile: [T0130OwnMember] = [
        .init(what: "method", signature: "average(of:)", file: T0130.useFile, line: 6),
        .init(what: "property", signature: "middle", file: T0130.useFile, line: 7),
        .init(what: "static property through sugar", signature: "blank", file: T0130.useFile, line: 8),
        .init(what: "static method", signature: "pair(_:_:)", file: T0130.useFile, line: 9),
        .init(what: "subscript", signature: "subscript(wrapping:)", file: T0130.useFile, line: 10),
        .init(what: "initializer", signature: "init(twice:)", file: T0130.useFile, line: 11),
        .init(what: "method of a constrained extension", signature: "total()", file: T0130.useFile, line: 12),
        .init(what: "property of a constrained extension", signature: "spread", file: T0130.useFile, line: 13),
        .init(what: "method of an extension of Collection", signature: "second()", file: T0130.useFile, line: 14),
        .init(what: "property of an extension of Collection", signature: "isLong", file: T0130.useFile, line: 15),
        .init(what: "method of an extension of Sequence", signature: "tally(of:)", file: T0130.useFile, line: 16),
        .init(what: "overload of a framework method", signature: "hasPrefix(_:)", file: T0130.useFile, line: 17),
        .init(what: "property named like a framework property", signature: "first", file: T0130.useFile, line: 18),
        .init(what: "static property through a specialization", signature: "blank", file: T0130.useFile, line: 24),
    ]

    /// The own members of Dictionary, declared and used in SameFile.swift.
    static let inSameFile: [T0130OwnMember] = [
        .init(what: "initializer", signature: "init(single:_:)", file: T0130.sameFile, line: 10),
        .init(what: "static property", signature: "none", file: T0130.sameFile, line: 11),
        .init(what: "property", signature: "isSingle", file: T0130.sameFile, line: 14),
        .init(what: "method", signature: "keyCount()", file: T0130.sameFile, line: 15),
        .init(what: "subscript", signature: "subscript(orZero:)", file: T0130.sameFile, line: 15),
    ]

    /// Records an issue for every symbol of `symbols` that has this signature and a use on this
    /// member's line: the own member reported as a framework symbol.
    func expectNotReported(in symbols: [ResolvedSymbol], sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        for symbol in symbols where symbol.english.text == signature {
            if symbol.uses.contains(SymbolUse(file: file, line: line)) {
                Issue.record(
                    "the program's own \(what) is reported: «\(T0130.rowWithUses(symbol))»", sourceLocation: sourceLocation)
            }
        }
    }
}
