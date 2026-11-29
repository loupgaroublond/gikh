// W07.1 (reading): InterfaceReader returns every counted declaration of the fixture interface,
// with namespaces, fallback contexts, skip reasons and lines.
// Plan: docs/w07-test-plan.md section 3.1 ("Reader"). Fixtures: Tests/Fixtures/W07/Kit.swiftinterface,
// config.yaml.

import Testing
import GikhCore

@Suite struct W07_1_Reader {

    static func expectedDeclarations() throws -> [InterfaceDeclaration] {
        [
            try W07.decl(.type, "Kit", "Box", line: 9),
            try W07.decl(.variable, "Kit.Box", "value", line: 10),
            try W07.decl(.initializer, "Kit.Box", "init(value:)", line: 11),
            try W07.decl(.function, "Kit.Box", "map(_:)", line: 12),
            try W07.decl(.function, "Kit.Box", "reset(to:)", line: 13),
            try W07.decl(.function, "Kit.Box", "count(of:)", line: 14),
            try W07.decl(.subscript, "Kit.Box", "subscript(slot:)", line: 16),
            try W07.decl(.variable, "Kit.Box", "old", skip: .deprecated, line: 20),
            try W07.decl(.type, "Kit.Box", "Label", line: 24),
            try W07.decl(.initializer, "Kit.Box.Label", "init()", skip: .noRenameNeeded, line: 25),
            try W07.decl(.type, "Kit", "Side", line: 28),
            try W07.decl(.enumCase, "Kit.Side", "leading", [.enumCasePattern], line: 29),
            try W07.decl(.enumCase, "Kit.Side", "trailing", [.enumCasePattern], line: 29),
            try W07.decl(.enumCase, "Kit.Side", "custom(_:)", [.enumCasePattern], line: 29),
            try W07.decl(.type, "Kit", "Shape", line: 31),
            try W07.decl(.variable, "Kit.Shape", "area", [.requirement], line: 32),
            try W07.decl(.function, "Kit.Shape", "describe()", line: 35),
            try W07.decl(.type, "Kit", "Store", line: 37),
            try W07.decl(.initializer, "Kit.Store", "init()", skip: .noRenameNeeded, line: 38),
            try W07.decl(.function, "Kit.Store", "load()", [.override], line: 39),
            try W07.decl(.function, "Kit", "makeBox(value:)", line: 42),
            try W07.decl(.function, "Kit", "log(_:)", skip: .variadic, line: 43),
            try W07.decl(.function, "Kit", "frobnicate()", line: 44),
        ]
    }

    @Test func theFixtureInterfaceGivesExactlyTheTwentyThreeDeclarationsInOrder() throws {
        let declarations = try InterfaceReader.declarations(in: try W07.kit(), config: try W07.config())
        let expected = try Self.expectedDeclarations()
        #expect(declarations.count == 23, "declaration count")
        #expect(declarations.map { fp($0) } == expected.map { fp($0) })
        for (index, pair) in zip(declarations, expected).enumerated() where fp(pair.0) != fp(pair.1) {
            Issue.record("declaration \(index + 1): got \(fp(pair.0)), expected \(fp(pair.1))")
        }
    }

    @Test func anInterfaceOfAModuleInNoGroupIsRejected() throws {
        let kit = try W07.kit()
        let other = InterfaceText(module: "Other", source: kit.source)
        expectBibliotekError(.interfaceOutsideGroups(module: "Other")) {
            try InterfaceReader.declarations(in: other, config: try W07.config())
        }
    }

    @Test func anInterfaceThatDoesNotParseIsRejectedWithTheFirstErrorLine() throws {
        let bad = InterfaceText(module: "Kit", source: SourceText(text: "public struct {", file: "bad.swiftinterface"))
        expectBibliotekError(.interfaceDoesNotParse(file: "bad.swiftinterface", line: 1)) {
            try InterfaceReader.declarations(in: bad, config: try W07.config())
        }
    }

    // MARK: Members of an underscored, internal protocol (amendment 1)

    @Test func membersOfAnUnderscoredProtocolAreProjectedOntoEachConformer() throws {
        let declarations = try InterfaceReader.declarations(in: try W07.pile(), config: try W07.pileConfig())
        let expected = [
            try W07.decl(.function, "Pile.Stack", "top()", line: 14, module: "Pile"),
            try W07.decl(.function, "Pile.Queue", "top()", line: 14, module: "Pile"),
            try W07.decl(.type, "Pile", "Stack", line: 16, module: "Pile"),
            try W07.decl(.variable, "Pile.Stack", "items", line: 17, module: "Pile"),
            try W07.decl(.initializer, "Pile.Stack", "init(items:)", line: 18, module: "Pile"),
            try W07.decl(.type, "Pile", "Queue", line: 20, module: "Pile"),
            try W07.decl(.variable, "Pile.Queue", "items", line: 21, module: "Pile"),
            try W07.decl(.initializer, "Pile.Queue", "init(items:)", line: 22, module: "Pile"),
        ]
        #expect(declarations.map { fp($0) } == expected.map { fp($0) })
    }
}
