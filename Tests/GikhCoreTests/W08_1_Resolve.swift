// W08.1: index resolution turns occurrences and the symbol table into the symbols a project uses
// (TL §3.3). Plan: docs/w08-test-plan.md section 2.1. Fixtures: Tests/Fixtures/W08/scan.

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_Resolve {

    @Test func theTwentyTwoSymbolsOfTheTableGoldenAreResolvedInOrder() throws {
        let symbols = try W08.noteToolSymbols()
        let expected = W08.tableRows(try W08.text("scan/expected.table.txt"))
        #expect(expected.count == 22)
        let actual = symbols.map { W08.row(of: $0) }
        #expect(actual.count == 22)
        for (index, pair) in zip(actual, expected).enumerated() {
            expectTextBytes(pair.0, pair.1, "row \(index + 1)")
        }
        #expect(actual.count == expected.count)
    }

    @Test func nothingIsUnresolvedInTheFixture() throws {
        let symbols = try W08.noteToolSymbols()
        #expect(symbols.allSatisfy { !$0.unresolved })
    }

    @Test func theProtocolRequirementImplementedByTheProjectHasTheRequirementContext() throws {
        let symbols = try W08.noteToolSymbols()
        let description = symbols.filter {
            $0.namespace.path == "Swift.CustomStringConvertible" && $0.english.text == "description"
        }
        try #require(description.count == 1)
        #expect(description[0].contexts == [.requirement])
        #expect(description[0].kind == .variable)
        expectScalars(description[0].module, "Swift")
    }

    @Test func aPlainReferenceHasNoContext() throws {
        let symbols = try W08.noteToolSymbols()
        let manager = symbols.filter { $0.namespace.path == "Foundation.FileManager" && $0.english.text == "default" }
        try #require(manager.count == 1)
        #expect(manager[0].contexts.isEmpty)
        #expect(manager[0].group == "Foundation")
        expectScalars(manager[0].module, "Foundation")
    }

    @Test func anExtensionMemberIsPlacedInTheExtendedModule() throws {
        let symbols = try W08.noteToolSymbols()
        // `String.uppercased()` is in Swift's graph; `Collection.map` is declared on a protocol.
        let map = symbols.filter { $0.namespace.path == "Swift.Collection" && $0.english.text == "map(_:)" }
        #expect(map.count == 1)
        let uppercased = symbols.filter { $0.namespace.path == "Swift.String" && $0.english.text == "uppercased()" }
        #expect(uppercased.count == 1)
        #expect(uppercased.first?.group == "Swift")
    }

    @Test func implicitAndProjectSymbolsDoNotAppear() throws {
        let symbols = try W08.noteToolSymbols()
        let forbidden: Set<String> = [
            "Decodable", "Encodable", "init(arrayLiteral:)", "appendLiteral(_:)", "Note", "title", "created",
            "NoteTool", "main()",
        ]
        for symbol in symbols {
            let name = symbol.english.text
            #expect(!forbidden.contains(name), "\(symbol.namespace.path) \(name) must not appear")
            #expect(!name.hasPrefix("getter:") && !name.hasPrefix("setter:"), "accessor \(name)")
            #expect(!symbol.namespace.path.hasPrefix("NoteTool"), "project namespace \(symbol.namespace.path)")
        }
    }

    @Test func everyUseIsInTheProjectFileAndSorted() throws {
        let symbols = try W08.noteToolSymbols()
        for symbol in symbols {
            #expect(!symbol.uses.isEmpty)
            #expect(symbol.uses.allSatisfy { $0.file == W08.noteToolSourceLabel })
            let lines = symbol.uses.map(\.line)
            #expect(lines == lines.sorted())
        }
    }

    @Test func aFileOutsideTheProjectContributesNoUses() throws {
        let occurrences = try W08.noteToolOccurrences()
        let moved = occurrences.map { occurrence -> IndexOccurrence in
            var copy = occurrence
            copy.file = "/elsewhere/" + occurrence.file
            return copy
        }
        let symbols = IndexResolution.resolve(
            occurrences: moved, isProjectFile: W08.isProjectFile, excludedUSRs: [],
            table: try W08.graphTable("scan"), config: try W08.config("scan"))
        #expect(symbols.isEmpty)
    }

    @Test func declaredUSRsCollectsTheProjectsOwnDeclarations() throws {
        let occurrences = try W08.noteToolOccurrences()
        let declared = IndexResolution.declaredUSRs(in: occurrences, isProjectFile: W08.isProjectFile)
        #expect(!declared.isEmpty)
        #expect(!declared.contains("c:objc(cs)NSFileManager(cpy)defaultManager"))
        let byModule = IndexResolution.declaredUSRs(in: occurrences, modules: ["NoteTool"])
        #expect(byModule == declared)
        #expect(IndexResolution.declaredUSRs(in: occurrences, modules: ["NoSuchModule"]).isEmpty)
    }
}
