// Task 0140: `ModelContainer(for: schema, configurations: configuration)` (swiftdata, LibraryStore.gikh:37).
// Measured (evidence/W07/gen2-tests-report.md §4): the English call resolves to the VARIADIC initializer
// `init(for: Schema, migrationPlan: … = nil, configurations: ModelConfiguration...)`. Swift cannot forward a
// variadic argument list, so that overload has no wrapper (BG §10, class `variadic`); the two array overloads of
// the same two signatures are wrapped, and the Yiddish call finds only them: "no exact matches in call to
// initializer". Written with the English labels on the Yiddish type name the call compiles and resolves to the
// very declaration the English twin resolves to (same USR).
//
// The fix is B→C's `variadic` fallback context (D-0071 item 6, task 0095), extended from functions the library
// could not wrap at all to overloads it could not wrap beside wrapped ones:
//  A. `BibliotekManifest.variadicEntries(converter:)` also gives one entry per distinct (namespace, English
//     signature) of the manifest's `unwrappedOverloads` items whose gap is `variadic`, with the Yiddish signature
//     of the wrapped manifest entry of that namespace and signature (the labels A→B wrote), and then one per
//     `incompleteFamilies` item whose gap is `variadic` and that is not yet listed, its labels through the
//     converter (as for `unwrapped` items; an initializer's base name is not converted and the Yiddish base name
//     is empty, as in the manifest). Order: `unwrapped`, `unwrappedOverloads`, `incompleteFamilies`.
//  B. B→C applies an entry whose namespace is a type and whose English base name is `init` to a call whose
//     callee is that type's Yiddish name (a manifest type entry: namespace of the type + `.` + its English name
//     is the entry's namespace) when every argument label of the call is one of the entry's Yiddish labels and
//     the call writes at least one label: each label is written in English, the type name stays Yiddish. The
//     first entry in order that matches wins. Every rewritten label gets a `fallback` source-map entry; C→B
//     gives Mode B back.
// Why "every call of those labels" and not "only the variadic ones": B→C has no types. English labels reach
// every original overload, variadic or not, so the call resolves exactly as its English twin does; the cost is
// English labels in Mode C where a wrapper would also have served (lines ה and ז below).
//
// Fixtures: Tests/Fixtures/T0140/ (manifest.yaml written by hand in the manifest's format; variadic-init.gikh and
// its expected Mode C code lines). No new declaration is needed; every test but the two marked compiles and
// FAILS at the head.

import Testing
import GikhCore

@Suite struct T0140_VariadicInitializer {

    static func manifest() throws -> BibliotekManifest {
        try BibliotekManifest.load(
            SourceText(text: try GenFixture.t0140.text("manifest.yaml"), file: "manifest.yaml"))
    }

    static func variadics() throws -> [DictionaryEntry] {
        try manifest().variadicEntries(converter: NameConverter(lexicon: try GenFixture.t0140.lexicon()))
    }

    static func dictionaries(variadics: [DictionaryEntry]? = nil) throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try T0104.keywords(), fallbacks: try FallbackTable(entries: []),
            bibliotek: try manifest(), variadics: try variadics ?? Self.variadics())
    }

    // MARK: A. the entries

    @Test func theManifestGivesAnEntryPerVariadicOverloadBesideAWrappedOne() throws {
        let entries = try Self.variadics()
        #expect(
            entries.map { fp($0) } == [
                // `unwrapped`, reason variadic (as before).
                fp(try plainEntry(.bibliotek, "Kit", "log(_:)", "לאג(_:)")),
                // `unwrappedOverloads`, gap variadic: once per signature, the wrapped entry's Yiddish (the
                // fixture lexicon has no word for `configurations` or `plan`).
                fp(try plainEntry(.bibliotek, "Kit.Box", "init(for:configurations:)", "(פאר:קאנפיגוראציעס:)")),
                fp(try plainEntry(.bibliotek, "Kit.Box", "init(for:plan:configurations:)", "(פאר:פלאן:קאנפיגוראציעס:)")),
                // `incompleteFamilies`, gap variadic, a signature with no wrapped overload: through the lexicon.
                fp(try plainEntry(.bibliotek, "Kit.Box", "init(for:only:)", "(פאר:בלויז:)")),
            ], "\(entries.map { fp($0) })")
    }

    @Test func aGapThatIsNotVariadicGivesNoEntry() throws {
        // `Kit.Box init(name:)` has a deprecated overload: recorded, never written in English. (Passes at the head.)
        #expect(!(try Self.variadics()).contains { $0.english.text == "init(name:)" })
    }

    // MARK: B. the calls

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try T0104.transpile(
            try GenFixture.t0140.text("variadic-init.gikh"), dictionaries: try Self.dictionaries())
        T0104.expectCodeLines(file, try GenFixture.t0140.text("variadic-init.expected"))
    }

    @Test func everyRewrittenLabelHasAFallbackEntryAndTheTypeNameHasNone() throws {
        let file = try T0104.transpile(
            """
            לאז א = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)

            """, dictionaries: try Self.dictionaries())
        #expect(
            T0104.fallbackRows(file) == [
                T0104.row(2, 23, 1, 16, "for", "פאר"),
                T0104.row(2, 31, 1, 24, "configurations", "קאנפיגוראציעס"),
            ], "\(T0104.fallbackRows(file))")
    }

    @Test func cToBGivesBackTheModeBText() throws {
        try T0104.expectRoundTrip(
            try GenFixture.t0140.text("variadic-init.gikh"), dictionaries: try Self.dictionaries())
    }

    @Test func aCallWithALabelNoVariadicEntryHasStaysYiddish() throws {
        // `(פאר:נאמען:)`: `נאמען` is a label of no variadic entry of the type, so nothing is rewritten, not even
        // `פאר`: a half-English call would reach no declaration at all.
        let file = try T0104.transpile(
            """
            לאז א = ״קעסטל(פאר: 1, נאמען: "א")

            """, dictionaries: try Self.dictionaries())
        T0104.expectCodeLines(
            file,
            """
            let א = ״קעסטל(פאר: 1, נאמען: "א")

            """)
        #expect(T0104.fallbackRows(file).isEmpty)
    }

    @Test func aCallWithoutLabelsIsLeftAlone() throws {
        let file = try T0104.transpile(
            """
            לאז א = ״קעסטל(1, 2)
            לאז ב = ״קעסטל()

            """, dictionaries: try Self.dictionaries())
        #expect(T0104.fallbackRows(file).isEmpty)
    }

    @Test func withoutTheEntriesNothingIsRewritten() throws {
        // The rule lives in the table: the manifest alone (dictionary 2) changes nothing. (Passes at the head.)
        let file = try T0104.transpile(
            try GenFixture.t0140.text("variadic-init.gikh"), dictionaries: try Self.dictionaries(variadics: []))
        #expect(T0104.fallbackRows(file).isEmpty)
    }

    @Test func theFunctionRuleIsUnchangedBesideIt() throws {
        // `לאג(…)` (an `unwrapped` variadic function) is still written in English, base name and all.
        let file = try T0104.transpile(
            """
            לאג(1, 2)
            לאז א = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)

            """, dictionaries: try Self.dictionaries())
        T0104.expectCodeLines(
            file,
            """
            log(1, 2)
            let א = ״קעסטל(for: 1, configurations: 2)

            """)
    }

    // MARK: The library

    @Test func theCompiledTableHasModelContainersVariadicInitializers() {
        // `CompiledBibliotek.variadics` (what `gikh transpile-for-build` and `gikh compile` pass): the manifest at
        // the head already records the three overloads in `unwrappedOverloads`; no regeneration is needed.
        for english in ["init(for:configurations:)", "init(for:migrationPlan:configurations:)"] {
            let found = CompiledBibliotek.variadics.filter {
                $0.namespace.path == "SwiftData.ModelContainer" && $0.english.text == english
            }
            #expect(found.count == 1, "\(found.count) variadic entries for SwiftData.ModelContainer \(english)")
            let wrapped = CompiledBibliotek.manifest.entries.first {
                $0.namespace.path == "SwiftData.ModelContainer" && $0.english.text == english
            }
            if let entry = found.first, let wrapped {
                expectScalars(entry.yiddish.text, wrapped.yiddish.text, "the labels A→B wrote for \(english)")
            }
        }
    }
}
