// W07.7: the SDK diff lists exactly the added and removed symbols.
// Plan: docs/w07-test-plan.md section 9.1. Fixtures: Tests/Fixtures/W07/Kit.swiftinterface,
// Kit-v2.swiftinterface, config.yaml.

import Testing
import GikhCore

@Suite struct W07_7_SDKDiff {

    @Test func theDiffOfKitAndKitV2IsExactlyTheFiveAddedAndThreeRemoved() throws {
        let result = try InterfaceDiff.diff(old: [try W07.kit()], new: [try W07.kitV2()], config: try W07.config())
        let added = [
            try W07.symbol("Kit", .type, "Grid"),
            try W07.symbol("Kit.Box", .function, "shuffled()"),
            try W07.symbol("Kit.Grid", .initializer, "init(rows:)"),
            try W07.symbol("Kit.Side", .enumCase, "center"),
            try W07.symbol("Kit.Store", .function, "load(force:)"),
        ]
        let removed = [
            try W07.symbol("Kit", .function, "frobnicate()"),
            try W07.symbol("Kit.Shape", .function, "describe()"),
            try W07.symbol("Kit.Store", .function, "load()"),
        ]
        #expect(result.added.map { fp($0) } == added.map { fp($0) }, "added")
        #expect(result.removed.map { fp($0) } == removed.map { fp($0) }, "removed")
        let text = """
            + Kit type Grid
            + Kit.Box func shuffled()
            + Kit.Grid init init(rows:)
            + Kit.Side case center
            + Kit.Store func load(force:)
            - Kit func frobnicate()
            - Kit.Shape func describe()
            - Kit.Store func load()

            """
        expectW07Bytes(result.text, text, "diff text")
    }

    @Test func theDiffOfAnInterfaceWithItselfIsEmpty() throws {
        let result = try InterfaceDiff.diff(old: [try W07.kit()], new: [try W07.kit()], config: try W07.config())
        #expect(result.added.isEmpty, "added")
        #expect(result.removed.isEmpty, "removed")
        expectW07Bytes(result.text, "", "text")
    }

    @Test func theSymbolsOfKitAreTheDeclarationsMinusTheDeprecatedOne() throws {
        let symbols = try InterfaceDiff.symbols(in: [try W07.kit()], config: try W07.config())
        #expect(symbols.count == 22)
        #expect(!symbols.contains(try W07.symbol("Kit.Box", .variable, "old")), "old is deprecated")
    }

    @Test func aSymbolsDescriptionIsNamespaceKindSignature() throws {
        expectScalars(try W07.symbol("Kit.Box", .function, "map(_:)").description, "Kit.Box func map(_:)")
    }
}
