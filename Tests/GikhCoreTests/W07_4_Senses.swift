// W07.4 (amendment 1): a selection item chooses the sense of an ambiguous word; a wrong or idle
// choice fails generation; no choice leaves the symbol unwrapped as ambiguous.
// Plan: docs/w07-test-plan.md section 6.1 ("Sense choice"). Fixtures: Tests/Fixtures/W07/ (the
// fixture lexicon, where `reset` has the senses `restore` and `restart`; selection line 11).

import Testing
import GikhCore

@Suite struct W07_4_Senses {

    static let line11 = "  - {namespace: Kit.Box, english: \"reset(to:)\", senses: {reset: restore}}"

    /// The fixture selection with line 11 replaced by `item`.
    static func selection(line11 item: String) throws -> [SelectedSymbol] {
        try W07.selection(try W07.replacingLine(line11, with: [item], in: try W07.selectionText()))
    }

    @Test func theStandardRunAppliesTheChosenSense() throws {
        let generation = try W07.generate()
        #expect(generation.files.count == 2, "file count")
        if let wrapper = generation.files.first {
            expectW07Bytes(wrapper.text, try W07.expectedWrapper(), "wrapper")
        }
        expectW07Bytes(generation.manifest.text, try W07.expectedManifestText(), "manifest")
    }

    @Test func theOtherSenseGivesTheOtherWordAndNothingElseChanges() throws {
        let selection = try Self.selection(
            line11: "  - {namespace: Kit.Box, english: \"reset(to:)\", senses: {reset: restart}}")
        let generation = try W07.generate(selection: selection)
        let wrapper = try W07.replacingLine(
            "    @_disfavoredOverload @_transparent public mutating func אפשטעל(צו value: Value) {",
            with: ["    @_disfavoredOverload @_transparent public mutating func נייסטארט(צו value: Value) {"],
            in: try W07.expectedWrapper())
        let manifest = try W07.replacingLine(
            "  - {namespace: \"Kit.Box\", english: \"reset(to:)\", yiddish: \"אפשטעל(צו:)\", kind: func}",
            with: ["  - {namespace: \"Kit.Box\", english: \"reset(to:)\", yiddish: \"נייסטארט(צו:)\", kind: func}"],
            in: try W07.expectedManifestText())
        #expect(generation.files.count == 2, "file count")
        if generation.files.count == 2 {
            expectW07Bytes(generation.files[0].text, wrapper, "wrapper with נייסטארט")
            expectW07Bytes(generation.files[1].text, try W07.expectedUmbrella(), "umbrella")
        }
        expectW07Bytes(generation.manifest.text, manifest, "manifest with נייסטארט")
    }

    @Test func noChoiceLeavesTheSymbolUnwrappedAsAmbiguous() throws {
        let selection = try Self.selection(line11: "  - {namespace: Kit.Box, english: \"reset(to:)\"}")
        let generation = try W07.generate(selection: selection)
        let manifest = generation.manifest
        #expect(
            !manifest.entries.contains { scalars($0.english.text) == scalars("reset(to:)") },
            "reset(to:) is not an entry")
        let expected = [
            try W07.unwrapped("Kit", "frobnicate()", .missingWords, .untranslated, words: ["frobnicate"]),
            try W07.unwrapped("Kit", "log(_:)", .variadic, .variadic),
            try W07.unwrapped("Kit.Box", "old", .deprecated, nil),
            try W07.unwrapped("Kit.Box", "reset(to:)", .ambiguousWords, .untranslated, words: ["reset"]),
            try W07.unwrapped("Kit.Store", "init()", .noRenameNeeded, nil),
        ]
        #expect(manifest.unwrapped.map { fp($0) } == expected.map { fp($0) }, "unwrapped")
        #expect(generation.files.count == 2, "file count")
        if let wrapper = generation.files.first {
            expectW07Bytes(wrapper.text, try W07.deletingLines(42...47, from: try W07.expectedWrapper()), "wrapper")
        }
        let words = try BibliotekGenerator.missingWords(
            interfaces: [try W07.kit()], config: try W07.config(), selection: selection, lexicon: try W07.lexicon())
        let expectedWords = [
            BibliotekMissingWord(english: "frobnicate", ambiguous: false, usedBy: ["Kit frobnicate()"]),
            BibliotekMissingWord(
                english: "reset", ambiguous: true, usedBy: ["Kit.Box reset(to:)"], senses: ["restore", "restart"]),
        ]
        #expect(words.map { fp($0) } == expectedWords.map { fp($0) }, "missing words")
    }

    @Test func aSenseTheLexiconDoesNotHaveFailsGeneration() throws {
        let selection = try Self.selection(
            line11: "  - {namespace: Kit.Box, english: \"reset(to:)\", senses: {reset: rewind}}")
        expectBibliotekError(.unknownSense(Loc(file: "selection.yaml", line: 11), word: "reset", sense: "rewind")) {
            try W07.generate(selection: selection)
        }
    }

    @Test func aSenseForAWordTheNameDoesNotUseFailsGeneration() throws {
        let selection = try Self.selection(
            line11: "  - {namespace: Kit.Box, english: \"reset(to:)\", senses: {reset: restore, frob: x}}")
        expectBibliotekError(.senseForUnusedWord(Loc(file: "selection.yaml", line: 11), word: "frob")) {
            try W07.generate(selection: selection)
        }
    }

    @Test func aSenseForAWordWithOneUntaggedEntryFailsGeneration() throws {
        let selection = try Self.selection(
            line11: "  - {namespace: Kit.Box, english: \"reset(to:)\", senses: {to: restore}}")
        expectBibliotekError(.unknownSense(Loc(file: "selection.yaml", line: 11), word: "to", sense: "restore")) {
            try W07.generate(selection: selection)
        }
    }
}
