// W07.6: dictionary 5 (macros and selectors) loads, validates and merges with dictionary 2.
// Plan: docs/w07-test-plan.md section 8.1. Fixtures: Tests/Fixtures/W07/macros-and-selectors.yaml,
// expected/manifest.yaml. (The test that B→C applies dictionary 5, w07-6.gikh / w07-6.expected,
// is added in a second batch once W04's B→C takes dictionary 5.)

import Testing
import GikhCore

@Suite struct W07_6_MacrosAndSelectors {

    @Test func theFixtureDictionaryLoadsFourEntriesInOrder() throws {
        let entries = try W07.dictionary5()
        let rows: [(String, String, String, Int, String, Bool)] = [
            ("#macro", "Model", "\u{05F4}מאדעל", 3, "0907", false),
            ("#macro", "Predicate", "\u{05F4}פרעדיקאט", 4, "0908", true),
            ("#macro", "Query(sort:)", "\u{05F4}פראגע(סארטיר:)", 5, "0907", false),
            ("#selector.Kit.Store", "load", "לאד", 7, "0909", false),
        ]
        let expected = try rows.map { row in
            MacroSelectorDictionary.Entry(
                entry: DictionaryEntry(
                    dictionary: .macrosAndSelectors, namespace: Namespace(row.0), english: try W07.sig(row.1),
                    yiddish: try W07.sig(row.2), location: Loc(file: "macros-and-selectors.yaml", line: row.3)),
                task: row.4, argumentsInEnglish: row.5)
        }
        #expect(entries.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func theSelectorNamespaceOfATypeIsPrefixed() {
        let namespace = MacroSelectorDictionary.selectorNamespace(of: Namespace("AppKit.NSApplication"))
        expectScalars(namespace.path, "#selector.AppKit.NSApplication", "selector namespace")
        expectScalars(MacroSelectorDictionary.macroNamespace.path, "#macro", "macro namespace")
    }

    @Test func dictionaryFiveMergesWithDictionaryTwo() throws {
        let entries = try W07.expectedManifest().dictionaryEntries + W07.dictionary5().map(\.entry)
        let error = thrownError { try NameMap(entries: entries) }
        #expect(error == nil, "\(error.map { fp($0) } ?? "")")
    }

    // MARK: Errors

    static let modelLine = "  - {english: Model, yiddish: \u{05F4}מאדעל, module: Kit, task: \"0907\"}"

    static func oneMacroFile(entry: String = modelLine, format: String = "1", selectors: Bool = true, extra: [String] = []) -> String {
        "format: \(format)\nmacros:\n\(entry)\n" + extra.map { $0 + "\n" }.joined() + (selectors ? "selectors: []\n" : "")
    }

    static func load(_ text: String) throws -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(SourceText(text: text, file: "t.yaml"))
    }

    @Test func theBaseOneMacroFileLoads() throws {
        #expect(try Self.load(Self.oneMacroFile()).count == 1)
    }

    @Test func fileLevelErrors() {
        expectBibliotekError(.unsupportedFormat(file: "t.yaml", found: "2"), "format 2") {
            try Self.load(Self.oneMacroFile(format: "2"))
        }
        expectBibliotekError(.missingKey(Loc(file: "t.yaml", line: 1), key: "selectors"), "no selectors") {
            try Self.load(Self.oneMacroFile(selectors: false))
        }
    }

    @Test func entryErrors() {
        let at3 = Loc(file: "t.yaml", line: 3)
        expectBibliotekError(.unknownKey(at3, key: "extra"), "extra key") {
            try Self.load(Self.oneMacroFile(
                entry: "  - {english: Model, yiddish: \u{05F4}מאדעל, module: Kit, task: \"0907\", extra: 1}"))
        }
        expectBibliotekError(.invalidValue(at3, key: "yiddish", problem: "shape differs"), "shape") {
            try Self.load(Self.oneMacroFile(
                entry: "  - {english: \"Query(sort:)\", yiddish: \u{05F4}פראגע, module: Kit, task: \"0907\"}"))
        }
        expectBibliotekError(.invalidValue(at3, key: "yiddish", problem: "format character"), "RLM") {
            try Self.load(Self.oneMacroFile(
                entry: #"  - {english: Model, yiddish: "\U0000200F"# + "\u{05F4}מאדעל" + #"", module: Kit, task: "0907"}"#))
        }
        expectBibliotekError(.invalidValue(at3, key: "task", problem: "not a task id"), "task 12") {
            try Self.load(Self.oneMacroFile(
                entry: "  - {english: Model, yiddish: \u{05F4}מאדעל, module: Kit, task: \"12\"}"))
        }
        expectBibliotekError(.invalidValue(at3, key: "arguments", problem: "not english"), "arguments") {
            try Self.load(Self.oneMacroFile(
                entry: "  - {english: Model, yiddish: \u{05F4}מאדעל, module: Kit, arguments: yiddish, task: \"0907\"}"))
        }
    }

    @Test func theEscapedFormatCharacterReachesTheLoader() {
        // Guards the fixture text itself: the YAML escape is eight digits, inside double quotes.
        let entry = #"  - {english: Model, yiddish: "\U0000200F"# + "\u{05F4}מאדעל" + #"", module: Kit, task: "0907"}"#
        #expect(scalars(entry).contains(0x5C) && !scalars(entry).contains(0x200F))
    }

    @Test func twoMacrosWithOneYiddishNameFailTheStrictMap() throws {
        let observable = "  - {english: Observable, yiddish: \u{05F4}מאדעל, module: Kit, task: \"0907\"}"
        let model = DictionaryEntry(
            dictionary: .macrosAndSelectors, namespace: Namespace("#macro"), english: try W07.sig("Model"),
            yiddish: try W07.sig("\u{05F4}מאדעל"), location: Loc(file: "t.yaml", line: 3))
        let second = DictionaryEntry(
            dictionary: .macrosAndSelectors, namespace: Namespace("#macro"), english: try W07.sig("Observable"),
            yiddish: try W07.sig("\u{05F4}מאדעל"), location: Loc(file: "t.yaml", line: 4))
        expectBibliotekError(
            .nameMap(.duplicateYiddishName(namespace: Namespace("#macro"), first: model, second: second))
        ) { try Self.load(Self.oneMacroFile(extra: [observable])) }
    }
}
