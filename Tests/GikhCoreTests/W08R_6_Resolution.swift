// Task 0116, F10: index resolution choices of D-0068 that the 95 locked W08 tests leave unpinned
// (evidence/W08/review.md F10, items 1, 2, 4, 5, 6, 7). Each test fails an implementation the
// review lists as passing the locked tests.
//
// Fixture Tests/Fixtures/W08R/resolve: a hand-made index dump of one project file
// `Sources/App/a.swift` (project module App), three small symbol graphs (Swift, Foundation, and
// Darwin, which no group of the fixture config holds). Dump lines:
//   3   `filter(_:)` of `_ArrayProtocol`, a USR no graph lists, received by `Array` (relation 4096)
//   4   `Data(fixture:)`: a type reference to `Data` and, at the same position, an initializer
//       USR no graph lists
//   5   `String.Encoding.utf8` twice on the line (columns 20 and 40), each recorded by two units
//       (modules App and AppTests: one file compiled for two targets); Foundation declares
//       `Encoding` inside `extension String` (swiftExtension Swift), `utf8` has no extension
//   7   `override func main()` of `Operation` (overrideOf a method that is no requirement)
//   8   `var description` implementing `CustomStringConvertible.description` (a requirement)
//   9   `func run()` implementing a USR no graph knows (of module ArgumentParser, not extracted)
//   10  `mystery()`: a C function no graph lists, no receiver
//   11  `sin(_:)`: declared by Darwin, in no group
//   12  `Thing` of a module `Symbols` no graph has been extracted for

import Foundation
import Testing
import GikhCore

@Suite struct W08R_6_Resolution {

    static func occurrences() throws -> [IndexOccurrence] {
        try IndexDump.parse(try W08R.text("resolve/index-dump.tsv"))
    }

    static func symbols() throws -> [ResolvedSymbol] {
        let occurrences = try occurrences()
        return IndexResolution.resolve(
            occurrences: occurrences, isProjectFile: W08.isProjectFile,
            excludedUSRs: IndexResolution.projectUSRs(in: occurrences, isProjectFile: W08.isProjectFile),
            table: try W08R.graphTable("resolve"), config: try W08R.config("resolve/config.yaml"))
    }

    static func symbol(_ english: String, in symbols: [ResolvedSymbol]) throws -> ResolvedSymbol {
        let matching = symbols.filter { W08R.sameScalars($0.english.text, english) }
        guard matching.count == 1 else {
            throw W08RFailure("\(matching.count) symbols named \(english): \(symbols.map { "\($0.namespace.path) \($0.english.text)" })")
        }
        return matching[0]
    }

    // Item 1: the host-type fallback (D-0068 item 3, TL §9 item 3).

    @Test func aMemberNoGraphListsTakesTheTypeThatReceivesIt() throws {
        let filter = try Self.symbol("filter(_:)", in: try Self.symbols())
        expectScalars(filter.namespace.path, "Swift.Array")
        #expect(!filter.unresolved)
        #expect(filter.group == "Swift")
        #expect(filter.kind == .function)
        #expect(filter.uses.map(\.line) == [3])
    }

    @Test func anInitializerNoGraphListsTakesTheTypeAtItsPosition() throws {
        let initializer = try Self.symbol("init(fixture:)", in: try Self.symbols())
        expectScalars(initializer.namespace.path, "Foundation.Data")
        #expect(!initializer.unresolved)
        #expect(initializer.kind == .initializer)
    }

    // Items 2 and 4: the dedupe (D-0068 item 4) and the home module of an enclosing extension
    // (D-0068 item 2).

    @Test func anOccurrenceRecordedByTwoUnitsCountsOnceAndTheEnclosingExtensionGivesTheHomeModule() throws {
        let utf8 = try Self.symbol("utf8", in: try Self.symbols())
        expectScalars(utf8.namespace.path, "Swift.String.Encoding")
        #expect(utf8.group == "Swift")
        expectScalars(utf8.module, "Swift")
        #expect(utf8.uses.map(\.line) == [5, 5], "two uses at two columns, each recorded twice: \(utf8.uses)")
    }

    // Item 5: override and requirement (TL §3.3 step 1c).

    @Test func anOverrideOfANonRequirementIsOverride() throws {
        let main = try Self.symbol("main()", in: try Self.symbols())
        expectScalars(main.namespace.path, "Foundation.Operation")
        #expect(main.contexts == [.override])
    }

    @Test func anImplementedRequirementIsRequirement() throws {
        let description = try Self.symbol("description", in: try Self.symbols())
        expectScalars(description.namespace.path, "Swift.CustomStringConvertible")
        #expect(description.contexts == [.requirement])
    }

    @Test func anImplementationOfAnUnknownSymbolIsRequirement() throws {
        let run = try Self.symbol("run()", in: try Self.symbols())
        #expect(run.contexts == [.requirement])
        #expect(run.unresolved)
    }

    // Item 6: unresolved and no-group symbols in index mode.

    @Test func aSymbolWithNoGraphAndNoHostIsUnresolved() throws {
        let mystery = try Self.symbol("mystery()", in: try Self.symbols())
        #expect(mystery.unresolved)
        expectScalars(mystery.namespace.path, "?")
        #expect(mystery.group == nil)
        #expect(mystery.kind == .function)
    }

    @Test func aSymbolOfAModuleInNoGroupIsNamespacedByItsModule() throws {
        let sin = try Self.symbol("sin(_:)", in: try Self.symbols())
        #expect(!sin.unresolved)
        #expect(sin.group == nil)
        expectScalars(sin.namespace.path, "Darwin")
    }

    @Test func theReportClassifiesUnresolvedAndNoGroupAndNeitherIsSelectable() throws {
        let dictionaries = ScanDictionaries(
            config: try W08R.config("resolve/config.yaml"), manifest: try W08.manifest("scan"),
            macros: try W08.macros("scan"), lexicon: nil)
        let report = ScanReport.build(
            label: "App", resolution: SymbolResolution(precision: .index, symbols: try Self.symbols()),
            dictionaries: dictionaries)
        let mystery = try #require(report.entries.first { $0.symbol.english.text == "mystery()" })
        #expect(mystery.status == .untranslated)
        expectScalars(mystery.reason, "unresolved")
        #expect(!mystery.selectable)
        let sin = try #require(report.entries.first { $0.symbol.english.text == "sin(_:)" })
        #expect(sin.status == .untranslated)
        expectScalars(sin.reason, "no-group")
        #expect(!sin.selectable)
        let filter = try #require(report.entries.first { $0.symbol.english.text == "filter(_:)" })
        #expect(filter.selectable)
    }

    // Item 7: the modules extracted on demand (TL §3.3 step 3c).

    @Test func theModulesToExtractAreThoseOfUnknownMangledUSRsInOrderOfFirstUse() throws {
        let occurrences = try Self.occurrences()
        let excluded = IndexResolution.projectUSRs(in: occurrences, isProjectFile: W08.isProjectFile)
        let table = try W08R.graphTable("resolve")
        #expect(
            IndexResolution.modulesToExtract(
                occurrences: occurrences, isProjectFile: W08.isProjectFile, excludedUSRs: excluded, table: table,
                known: ["App"]) == ["Foundation", "ArgumentParser", "Symbols"])
        #expect(
            IndexResolution.modulesToExtract(
                occurrences: occurrences, isProjectFile: W08.isProjectFile, excludedUSRs: excluded, table: table,
                known: ["App", "Foundation", "ArgumentParser"]) == ["Symbols"])
    }
}
