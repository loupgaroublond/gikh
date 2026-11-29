// W07.5: every selected symbol is wrapped or unwrapped with a reason and, where needed, a fallback
// class that has a task.
// Plan: docs/w07-test-plan.md section 7.1. Fixtures: Tests/Fixtures/W07/ (standard run).

import Testing
import GikhCore

@Suite struct W07_5_Coverage {

    @Test func everySelectedSymbolAppearsExactlyOnceAsEntryOrUnwrapped() throws {
        let manifest = try W07.generate().manifest
        let keys = manifest.entries.map { "\(fp($0.namespace)) \(fp($0.english))" }
            + manifest.unwrapped.map { "\(fp($0.namespace)) \(fp($0.english))" }
        #expect(keys.count == 22, "entries + unwrapped")
        for (namespace, english) in W07.selectedPairs {
            let key = "\(fp(Namespace(namespace))) \(fp(try W07.sig(english)))"
            #expect(keys.filter { $0 == key }.count == 1, "\(namespace) \(english)")
        }
    }

    @Test func theUnwrappedSymbolsAndTheirReasonsAreExactlyTheFour() throws {
        let manifest = try W07.generate().manifest
        #expect(manifest.unwrapped.map { fp($0) } == (try W07.expectedUnwrapped()).map { fp($0) })
    }

    @Test func fallbackTasksListOnlyTheClassesUsed() throws {
        let manifest = try W07.generate().manifest
        #expect(fp(manifest.fallbackTasks) == fp(W07.expectedFallbackTasks))
        #expect(manifest.fallbackTasks[.unsupported] == nil, "unsupported is unused")
    }

    // MARK: requirementFallbacks (amendment 1, BG section 16.1 item 6)

    @Test func theStandardRunsRequirementFallbacksAreExactlyTheShapeArea() throws {
        let manifest = try W07.generate().manifest
        let expected = FallbackEntry(
            kind: .requirement, protocolName: "\u{05F4}פארעם", englishProtocol: "Kit.Shape", member: "שטח",
            englishMember: "area", task: "0901", location: nil)
        #expect(manifest.requirementFallbacks.map { fp($0) } == [fp(expected)])
    }

    @Test func thePileRunHasNoRequirementFallback() throws {
        let manifest = try W07.generatePile().manifest
        #expect(manifest.requirementFallbacks.map { fp($0) } == [])
    }

    @Test func aUsedFallbackClassWithoutATaskFailsGeneration() throws {
        let text = try W07.replacingLine(
            "  - {class: variadic, task: \"0904\"}", with: [], in: try W07.configText())
        let config = try W07.config(text)
        expectBibliotekError(.fallbackClassWithoutTask(.variadic)) { try W07.generate(config: config) }
    }

    @Test func aSelectedSymbolFoundInNoInterfaceFailsGeneration() throws {
        let text = try W07.insertingLines(
            ["  - {namespace: Kit.Box, english: \"frob()\"}"], after: 24, in: try W07.selectionText())
        let selection = try W07.selection(text)
        expectBibliotekError(
            .selectedSymbolNotFound(
                namespace: Namespace("Kit.Box"), english: try W07.sig("frob()"),
                location: Loc(file: "selection.yaml", line: 25))
        ) { try W07.generate(selection: selection) }
    }
}
