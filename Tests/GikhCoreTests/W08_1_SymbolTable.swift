// W08.1: the symbol table reads symbol graphs: USR -> module, name path, kind, requirement.
// Plan: docs/w08-test-plan.md section 2.1. Fixtures: Tests/Fixtures/W08/scan/symbolgraphs.

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_SymbolTable {

    @Test func theClassPropertyDefaultIsFoundationFileManagerDefault() throws {
        let table = try W08.graphTable("scan")
        let symbol = try #require(table.symbol(usr: "c:objc(cs)NSFileManager(cpy)defaultManager"))
        expectScalars(symbol.module, "Foundation")
        #expect(symbol.pathComponents == ["FileManager", "default"])
        expectScalars(symbol.kindIdentifier, "swift.type.property")
    }

    @Test func aRequirementOfAProtocolIsMarked() throws {
        let table = try W08.graphTable("scan")
        let symbol = try #require(table.symbol(usr: "s:s23CustomStringConvertibleP11descriptionSSvp"))
        #expect(symbol.isRequirement)
        let notRequirement = try #require(table.symbol(usr: "c:objc(cs)NSFileManager(cpy)defaultManager"))
        #expect(!notRequirement.isRequirement)
    }

    @Test func anExtensionMemberKeepsItsExtendedModule() throws {
        let table = try W08.graphTable("scan")
        let symbol = try #require(table.symbol(usr: "s:SS10uppercasedSSyF"))
        #expect(symbol.extendedModule == "Swift")
    }

    @Test func anUnknownUSRIsNil() throws {
        let table = try W08.graphTable("scan")
        #expect(table.symbol(usr: "s:no.such.usr") == nil)
    }

    /// The Foundation graph with its module renamed and `FileManager.default` renamed, so that two
    /// graphs list one USR differently.
    private func renamedFoundationGraph() throws -> SourceText {
        let data = try W08.data("scan/symbolgraphs/Foundation.symbols.json")
        var root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        var module = try #require(root["module"] as? [String: Any])
        module["name"] = "Dup"
        root["module"] = module
        var symbols = try #require(root["symbols"] as? [[String: Any]])
        var changed = 0
        for index in symbols.indices {
            let identifier = symbols[index]["identifier"] as? [String: Any]
            if identifier?["precise"] as? String == "c:objc(cs)NSFileManager(cpy)defaultManager" {
                symbols[index]["pathComponents"] = ["Other", "default"]
                changed += 1
            }
        }
        try #require(changed == 1)
        root["symbols"] = symbols
        let out = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        return SourceText(text: String(decoding: out, as: UTF8.self), file: "Dup.symbols.json")
    }

    @Test func whenTwoGraphsListOneUSRTheFirstWins() throws {
        let dup = try renamedFoundationGraph()
        let foundation = try W08.source("scan/symbolgraphs/Foundation.symbols.json")
        let usr = "c:objc(cs)NSFileManager(cpy)defaultManager"

        let dupFirst = try SymbolGraphTable(graphs: [dup, foundation])
        let first = try #require(dupFirst.symbol(usr: usr))
        expectScalars(first.module, "Dup")
        #expect(first.pathComponents == ["Other", "default"])

        let foundationFirst = try SymbolGraphTable(graphs: [foundation, dup])
        let second = try #require(foundationFirst.symbol(usr: usr))
        expectScalars(second.module, "Foundation")
        #expect(second.pathComponents == ["FileManager", "default"])
    }

    @Test func theAuditGraphsLoadToo() throws {
        let table = try W08.graphTable("audit")
        // Every USR of the audit client's index that the graphs know resolves to a module.
        let occurrences = try IndexDump.parse(try W08.text("audit/index-dump.tsv"))
        let known = occurrences.compactMap { table.symbol(usr: $0.usr) }
        #expect(!known.isEmpty)
    }
}
