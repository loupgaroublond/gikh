// HELD (task 0104): needs two declarations that do not exist yet. Moved to
// Tests/GikhCoreTests/T0104_VariadicFallback.swift by the implementer once they exist:
//
//   extension ModeCDictionaries {
//       /// Variadic framework functions written in English (fallback class `variadic`, BG §10):
//       /// one entry per function, Yiddish signature ↔ English signature in its namespace.
//       public var variadics: [DictionaryEntry]          // stored, default []
//   }
//   public init(keywords:fallbacks:bibliotek:macros:variadics:)  // `variadics: [DictionaryEntry] = []`,
//                                                         // added last so every existing call compiles
//   extension BibliotekManifest {
//       /// One `.bibliotek` entry per `unwrapped` item with reason `variadic`, in manifest order:
//       /// namespace and English as recorded; the Yiddish base name and each label through
//       /// `converter.toYiddish` (`_` stays `_`); an item with a conversion issue is left out.
//       public func variadicEntries(converter: NameConverter) -> [DictionaryEntry]
//   }
//
// The CLI (`transpile-for-build`, `compile`) passes
// `CompiledBibliotek.manifest.variadicEntries(converter: NameConverter(lexicon: CompiledLexicon.lexicon))`
// (check W04.11 proves that end to end with `דרוקן`).
//
// Task 0104 / fallback task 0095: B→C writes a variadic framework function in English. The rule
// (evidence/W04/0104-tests-report.md, "Fallback rules"):
//  * a call `N(…)` (unqualified callee) matches an entry whose namespace is a module (no `.`); a call
//    `x.N(…)` matches an entry whose namespace is a type (has a `.`);
//  * N equals the entry's Yiddish base name, and every argument label of the call is one of the
//    entry's Yiddish labels; the first such entry in order wins;
//  * the base name and each such label are written in English;
//  * not when the file declares the name N itself;
//  * every rewritten token gets a `fallback` source-map entry; C→B gives Mode B back.

import Testing
import GikhCore

@Suite struct T0104_VariadicFallback {

    static func variadics() throws -> [DictionaryEntry] {
        [
            try plainEntry(.bibliotek, "Kit", "log(_:separator:)", "לאג(_:טיילער:)"),
            try plainEntry(.bibliotek, "Kit.View", "trace(_:)", "שפור(_:)"),
        ]
    }

    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try T0104.keywords(), fallbacks: try FallbackTable(entries: []),
            bibliotek: try T0104.manifest(), variadics: try variadics())
    }

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try T0104.transpile(try T0104.text("variadic.gikh"), dictionaries: try Self.dictionaries())
        T0104.expectCodeLines(file, try T0104.text("variadic.expected"))
    }

    @Test func everyRewrittenTokenHasAFallbackEntry() throws {
        let file = try T0104.transpile(try T0104.text("variadic.gikh"), dictionaries: try Self.dictionaries())
        #expect(
            T0104.fallbackRows(file) == [
                T0104.row(2, 1, 1, 1, "log", "לאג"),
                T0104.row(3, 1, 2, 1, "log", "לאג"),
                T0104.row(3, 11, 2, 11, "separator", "טיילער"),
                T0104.row(6, 8, 5, 7, "trace", "שפור"),
            ])
    }

    @Test func cToBGivesBackTheModeBText() throws {
        try T0104.expectRoundTrip(try T0104.text("variadic.gikh"), dictionaries: try Self.dictionaries())
    }

    @Test func aNameTheFileDeclaresIsTheProgramsOwn() throws {
        let file = try T0104.transpile(
            """
            פונקציע לאג(_ א: Int, טיילער: Int) {}
            לאג(1, טיילער: 2)

            """, dictionaries: try Self.dictionaries())
        T0104.expectCodeLines(
            file,
            """
            func לאג(_ א: Int, טיילער: Int) {}
            לאג(1, טיילער: 2)

            """)
    }

    @Test func withoutVariadicEntriesNothingIsRenamed() throws {
        let file = try T0104.transpile(try T0104.text("variadic.gikh"))
        #expect(T0104.fallbackRows(file).isEmpty)
    }

    @Test func theManifestGivesOneEntryPerVariadicItemThroughTheLexicon() throws {
        // W07's fixture manifest records `Kit.log(_:)` as variadic; W07's fixture lexicon has
        // log → לאג. The other unwrapped items (missing-words, deprecated, no-rename-needed) give none.
        let entries = try W07.expectedManifest().variadicEntries(converter: NameConverter(lexicon: try W07.lexicon()))
        #expect(entries.map { fp($0) } == [fp(try plainEntry(.bibliotek, "Kit", "log(_:)", "לאג(_:)"))])
    }

    @Test func anItemWithAMissingWordGivesNoEntry() throws {
        // T0104's manifest: `log(_:separator:)` and `trace(_:)`; W07's lexicon has `log` but neither
        // `separator` nor `trace`.
        let entries = try T0104.manifest().variadicEntries(converter: NameConverter(lexicon: try W07.lexicon()))
        #expect(entries.isEmpty, "\(entries.map { fp($0) })")
    }
}
