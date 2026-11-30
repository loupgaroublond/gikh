// W09 P10 (Q5): built-in attributes (`@escaping`, `@discardableResult`, and `@autoclosure`,
// `@Sendable`, `@unknown` where they occur). Dictionary 5 gains an `attributes:` section; B→C writes
// them in English. New fallback class `attribute`. Rules (evidence/W09/btoc-tests-report.md §3.4):
//  * `attributes:` entries `{english, yiddish, task}`, loaded into namespace `#attribute`; the four
//    new sections are optional (today's file, without them, still loads);
//  * an attribute (declaration or type attribute) whose name is a plain identifier equal to an
//    entry's Yiddish is written with the English name, one `fallback` entry;
//  * not: the same word as a name anywhere else, and nothing in a file that declares a type of
//    that name (a project property wrapper);
//  * C→B restores it.
// The loader's rules for all four new sections are pinned here too.

import Testing
import GikhCore

@Suite struct W09_4_Attributes {

    static func transpile(_ modeB: String) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try W09.dictionaries())
    }

    static func load(_ text: String) throws -> [MacroSelectorDictionary.Entry] {
        try MacroSelectorDictionary.load(SourceText(text: text, file: "t.yaml"))
    }

    static let head = "format: 1\nmacros: []\nselectors: []\n"

    // MARK: Dictionary 5

    @Test func theFourSectionsLoadInFileOrderAfterMacrosAndSelectors() throws {
        let entries = try W09.dictionary5()
        #expect(
            entries.map { "\($0.entry.namespace.path) \(fp($0.entry.english.text)) \(fp($0.entry.yiddish.text))" } == [
                "#macro \(fp("Model")) \(fp("\u{05F4}מאדעל"))",
                "#macro \(fp("Predicate")) \(fp("\u{05F4}פרעדיקאט"))",
                "#attribute \(fp("escaping")) \(fp("אנטלויפנדיק"))",
                "#attribute \(fp("discardableResult")) \(fp("אומגענוצט\u{05BE}רעזולטאט"))",
                "#builtin-label \(fp("keyPath")) \(fp("שליסל\u{05BE}וועג"))",
                "#tuple-label \(fp("offset")) \(fp("פאררוקונג"))",
                "#tuple-label \(fp("element")) \(fp("עלעמענט"))",
                "#implicit-name \(fp("error")) \(fp("טעות"))",
                "#implicit-name \(fp("newValue")) \(fp("נייע\u{05BE}ווערט"))",
                "#implicit-name \(fp("oldValue")) \(fp("אלטע\u{05BE}ווערט"))",
            ])
        #expect(entries.filter { $0.entry.namespace.path == "#attribute" }.map(\.task) == ["9101", "9101"])
        #expect(entries.allSatisfy { $0.entry.dictionary == .macrosAndSelectors })
        #expect(entries.filter { $0.argumentsInEnglish }.map(\.entry.english.text) == ["Predicate"], "only the macro's flag")
        #expect(entries.filter { $0.entry.namespace.path == "#implicit-name" }.map(\.task) == ["", "", ""], "no task")
    }

    @Test func theNewSectionsAreOptional() throws {
        #expect(try Self.load(Self.head).isEmpty)
    }

    @Test func theNewSectionsEntryRules() {
        let at5 = Loc(file: "t.yaml", line: 5)
        expectBibliotekError(.missingKey(at5, key: "task"), "an attribute needs a task") {
            try Self.load(Self.head + "attributes:\n  - {english: escaping, yiddish: אנטלויפנדיק}\n")
        }
        expectBibliotekError(.unknownKey(at5, key: "task"), "an implicit name has no task") {
            try Self.load(Self.head + "implicit-names:\n  - {english: error, yiddish: טעות, task: \"9104\"}\n")
        }
        expectBibliotekError(
            .invalidValue(at5, key: "english", problem: "not an implicit name"), "only error, newValue, oldValue"
        ) {
            try Self.load(Self.head + "implicit-names:\n  - {english: value, yiddish: ווערט}\n")
        }
        expectBibliotekError(.invalidValue(at5, key: "english", problem: "not an identifier"), "a plain name") {
            try Self.load(Self.head + "tuple-labels:\n  - {english: \"offset(x:)\", yiddish: פאררוקונג, task: \"9103\"}\n")
        }
        expectBibliotekError(.invalidValue(at5, key: "task", problem: "not a task id"), "task") {
            try Self.load(Self.head + "builtin-labels:\n  - {english: keyPath, yiddish: שליסל־וועג, task: \"91\"}\n")
        }
    }

    @Test func twoEntriesWithOneYiddishNameInASectionFailTheStrictMap() {
        let text = Self.head + "attributes:\n  - {english: escaping, yiddish: א, task: \"9101\"}\n"
            + "  - {english: autoclosure, yiddish: א, task: \"9101\"}\n"
        let error = thrownBibliotekError { try Self.load(text) }
        if case .nameMap(.duplicateYiddishName(let namespace, _, _))? = error {
            #expect(namespace.path == "#attribute")
        } else {
            Issue.record("expected a duplicate Yiddish name in #attribute, got \(String(describing: error))")
        }
    }

    // MARK: B→C

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("attribute.gikh"))
        W09.expectCodeLines(file, try W09.text("attribute.expected"))
    }

    @Test func everyAttributeHasOneFallbackEntry() throws {
        let file = try Self.transpile(try W09.text("attribute.gikh"))
        #expect(
            W09.fallbackRows(file) == [
                W09.row(.fallback, 4, 29, 3, 23, "escaping", "אנטלויפנדיק"),
                W09.row(.fallback, 7, 6, 6, 6, "discardableResult", "אומגענוצט\u{05BE}רעזולטאט"),
            ])
        #expect(W09.insertedRows(file) == [])
    }

    @Test func theFixtureKeepsTheInvariantsAndRoundTrips() throws {
        let modeB = try W09.text("attribute.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB), modeB)
        try W09.expectRoundTrip(modeB, dictionaries: try W09.dictionaries())
    }

    @Test func theWordAsANameStaysYiddish() throws {
        let file = try Self.transpile(
            """
            לאז אנטלויפנדיק = 1
            פונקציע פ(אנטלויפנדיק: Int) -> Int { אנטלויפנדיק }

            """)
        W09.expectCodeLines(
            file,
            """
            let אנטלויפנדיק = 1
            func פ(אנטלויפנדיק: Int) -> Int { אנטלויפנדיק }

            """)
        W09.expectNoRewrite(file)
    }

    @Test func aFileThatDeclaresATypeOfThatNameKeepsTheAttribute() throws {
        let file = try Self.transpile(
            """
            סטרוקטור אנטלויפנדיק {}
            @אנטלויפנדיק בייטל ק = 1

            """)
        W09.expectCodeLines(
            file,
            """
            struct אנטלויפנדיק {}
            @אנטלויפנדיק var ק = 1

            """)
        W09.expectNoRewrite(file)
    }

    @Test func withoutTheSectionNothingChanges() throws {
        let file = try W09.transpile(
            try W09.text("attribute.gikh"), dictionaries: try W09.dictionariesWithoutNewSections())
        W09.expectNoRewrite(file)
    }
}
