// W09 P7 (task 0092, requirement fallbacks), items (a), (b), (c) and (e) of docs/w09-test-plan.md
// §1.1; item (d), the per-target prepass, is held (Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt)
// because it needs new declarations. Rules (evidence/W09/btoc-tests-report.md §3.1):
//  (a) when a declaration in a conforming type or extension witnesses a dictionary-2 requirement
//      whose Yiddish signature it matches exactly (base name and every argument label, `_`
//      included), its base name AND its argument labels are written in English. A label that
//      differs and has a separate internal name is replaced; a label that has none (the parameter
//      is written once, as in `גוף(אינהאלט: Int)`) gets the English label inserted before it,
//      followed by one space (`body(content אינהאלט: Int)`), so the body's uses of the Yiddish
//      name stay valid. Initializers (`init(configuration:)`) take part, by their labels. A
//      function whose base name is a requirement's but whose labels match no requirement
//      signature is an overload: it stays entirely Yiddish.
//  (b) the protocols a declaration lists are followed through the manifest's `parents:` (Q9),
//      transitively, so `״אסינכראן־באפעל` reaches the requirements of `״באפעל` and
//      `״ארגומענטן`; a parent's conformer does not get a child's requirements; a cycle ends.
//  (c) `static let`, `let`, `static var` and `var` declarations alike.
//  (e) in a generic `where` clause, a member-type component is written in English when it is
//      the Yiddish of a dictionary-2 requirement type (an associated type) and its base is a
//      generic parameter, `Self`, or itself such a requirement type; components elsewhere (a
//      return type, a parameter type, an inheritance clause), bare first components, and names
//      the file declares itself stay Yiddish.
// Every rewritten or inserted token has one `fallback` source-map entry; an inserted token's entry
// has an empty `gikhText` and the Mode B position of the token it was inserted before. C→B gives
// the Mode B text back byte for byte.

import Testing
import GikhCore

@Suite struct W09_1_RequirementContexts {

    /// The dictionaries of these tests: a manifest (by default the one without `parents:`, which
    /// today's reader loads, so that the guard tests run at the head), its requirement fallbacks as
    /// the fallback table (as the commands build them), no dictionary 5.
    static func dictionaries(_ manifest: BibliotekManifest? = nil) throws -> ModeCDictionaries {
        try W09.dictionaries(manifest: try manifest ?? W09.manifest(), macros: [])
    }

    static func transpile(_ modeB: String, _ manifest: BibliotekManifest? = nil) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try dictionaries(manifest))
    }

    // MARK: (a), (b), (c): the fixture

    @Test func theRequirementFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("requirements.gikh"), try W09.refinementManifest())
        W09.expectCodeLines(file, try W09.text("requirements.expected"))
    }

    @Test func everyRenamedOrInsertedTokenHasOneFallbackEntry() throws {
        let file = try Self.transpile(try W09.text("requirements.gikh"), try W09.refinementManifest())
        let rows = [
            W09.row(.fallback, 3, 10, 2, 13, "path", "וועג"),
            W09.row(.fallback, 3, 15, 2, 18, "in", "אין"),
            W09.row(.fallback, 7, 10, 6, 13, "body", "גוף"),
            W09.row(.fallback, 7, 15, 6, 17, "content", ""),
            W09.row(.fallback, 11, 10, 10, 12, "configuration", ""),
            W09.row(.fallback, 12, 10, 11, 13, "fileWrapper", "איינוויקל"),
            W09.row(.fallback, 12, 22, 11, 23, "configuration", ""),
            W09.row(.fallback, 15, 10, 14, 13, "makeView", "מאך\u{05BE}בליק"),
            W09.row(.fallback, 15, 19, 14, 22, "context", "קאנטעקסט"),
            W09.row(.fallback, 16, 10, 15, 13, "updateView", "דערהיינטיק\u{05BE}בליק"),
            W09.row(.fallback, 16, 38, 15, 42, "context", ""),
            W09.row(.fallback, 19, 16, 18, 16, "configuration", "קאנפיגוראציע"),
            W09.row(.fallback, 20, 10, 19, 13, "validate", "באשטעטיק"),
            W09.row(.fallback, 21, 10, 20, 13, "run", "לויף"),
            W09.row(.fallback, 24, 16, 23, 18, "configuration", "קאנפיגוראציע"),
            W09.row(.fallback, 28, 9, 27, 9, "id", "איידי"),
        ]
        #expect(W09.fallbackRows(file) == rows)
        // The only inserted tokens are the three inserted labels.
        #expect(W09.insertedRows(file) == [rows[3], rows[4], rows[6], rows[10]])
    }

    @Test func aCompilerPositionOnAnInsertedLabelMapsToTheParameterName() throws {
        // Mode C line 7 is `    func body(content אינהאלט: Int) …` (`content` at byte column 15);
        // the compiler reports .gikh line 6.
        let file = try Self.transpile(try W09.text("requirements.gikh"), try W09.refinementManifest())
        #expect(file.sourceMap.gikhPosition(line: 6, swiftColumn: 15) == LineColumn(line: 6, column: 17))
        #expect(file.sourceMap.gikhPosition(line: 6, swiftColumn: 20) == LineColumn(line: 6, column: 17))
        #expect(file.sourceMap.gikhPosition(line: 6, swiftColumn: 23) == LineColumn(line: 6, column: 17), "the name")
    }

    @Test func theRequirementFixturesMapKeepsTheInvariants() throws {
        let modeB = try W09.text("requirements.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB, try W09.refinementManifest()), modeB)
    }

    @Test func cToBGivesBackTheRequirementFixture() throws {
        try W09.expectRoundTrip(
            try W09.text("requirements.gikh"), dictionaries: try Self.dictionaries(try W09.refinementManifest()))
    }

    // MARK: (a) more label cases

    @Test func anExtensionThatListsTheProtocolGetsTheLabelsToo() throws {
        let modeB = """
            סטרוקטור ״שפעטער {}
            פארלענגערונג ״שפעטער: ״מאדיפיקאטאר {
                פונקציע גוף(אינהאלט: Int) -> Int { אינהאלט }
            }

            """
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file,
            """
            struct ״שפעטער {}
            extension ״שפעטער: ״מאדיפיקאטאר {
                func body(content אינהאלט: Int) -> Int { אינהאלט }
            }

            """)
        try W09.expectRoundTrip(modeB, dictionaries: try Self.dictionaries())
    }

    @Test func anOverloadWithOtherLabelsStaysYiddishEvenWithTheBaseNameInTheTable() throws {
        // The fallback table derived from the manifest lists `וועג` → `path` by base name; the
        // manifest's signature `וועג(אין:)` decides: `וועג(צו:)` is not the requirement.
        let file = try Self.transpile(
            """
            סטרוקטור ״ב: ״פארעם {
                פונקציע וועג(צו ציל: Int) -> Int { ציל }
                פונקציע וועג(_ ציל: Int) -> Int { ציל }
            }

            """)
        W09.expectCodeLines(
            file,
            """
            struct ״ב: ״פארעם {
                func וועג(צו ציל: Int) -> Int { ציל }
                func וועג(_ ציל: Int) -> Int { ציל }
            }

            """)
        W09.expectNoRewrite(file)
    }

    @Test func callsAndReferencesOfARequirementStayYiddish() throws {
        let file = try Self.transpile(
            """
            לאז ר = ״ראם().וועג(אין: 1)
            לאז ק = ״קארטל().גוף(אינהאלט: 2)
            לאז ד = פרוביר ״טעקסט־דאקומענט(קאנפיגוראציע: 3)

            """)
        W09.expectCodeLines(
            file,
            """
            let ר = ״ראם().וועג(אין: 1)
            let ק = ״קארטל().גוף(אינהאלט: 2)
            let ד = try ״טעקסט־דאקומענט(קאנפיגוראציע: 3)

            """)
        W09.expectNoRewrite(file)
    }

    @Test func aTypeThatDoesNotListTheProtocolAndANestedTypeStayYiddish() throws {
        let file = try Self.transpile(
            """
            סטרוקטור ״אנדער {
                פונקציע וועג(אין ג: Int) -> Int { ג }
            }
            סטרוקטור ״ראם: ״פארעם {
                פונקציע וועג(אין ג: Int) -> Int { ג }
                סטרוקטור ״אינעווייניק {
                    פונקציע וועג(אין ג: Int) -> Int { ג }
                    פונקציע גוף(אינהאלט: Int) -> Int { אינהאלט }
                }
            }

            """)
        W09.expectCodeLines(
            file,
            """
            struct ״אנדער {
                func וועג(אין ג: Int) -> Int { ג }
            }
            struct ״ראם: ״פארעם {
                func path(in ג: Int) -> Int { ג }
                struct ״אינעווייניק {
                    func וועג(אין ג: Int) -> Int { ג }
                    func גוף(אינהאלט: Int) -> Int { אינהאלט }
                }
            }

            """)
    }

    @Test func aProtocolTheFileDeclaresItselfIsNotTheManifests() throws {
        // `״פארעם` is the program's own protocol here: nothing of Kit.Shape applies.
        let file = try Self.transpile(
            """
            פראטאקאל ״פארעם {}
            סטרוקטור ״ראם: ״פארעם {
                פונקציע וועג(אין ג: Int) -> Int { ג }
            }

            """)
        W09.expectCodeLines(
            file,
            """
            protocol ״פארעם {}
            struct ״ראם: ״פארעם {
                func וועג(אין ג: Int) -> Int { ג }
            }

            """)
        W09.expectNoRewrite(file)
    }

    @Test func withoutAManifestOnlyTheTablesBaseNameIsRenamed() throws {
        // Guard (W04's rule, unchanged): a fallback table without dictionary 2 renames base names
        // only, and inserts nothing.
        let manifest = try W09.manifest()
        let dictionaries = ModeCDictionaries(
            keywords: try W09.keywords(), fallbacks: try FallbackTable(entries: manifest.requirementFallbacks))
        let file = try W09.transpile(
            """
            סטרוקטור ״קארטל: ״מאדיפיקאטאר {
                פונקציע גוף(אינהאלט: Int) -> Int { אינהאלט }
            }

            """, dictionaries: dictionaries)
        W09.expectCodeLines(
            file,
            """
            struct ״קארטל: ״מאדיפיקאטאר {
                func body(אינהאלט: Int) -> Int { אינהאלט }
            }

            """)
        #expect(W09.insertedRows(file) == [])
    }

    // MARK: (b) refinement

    @Test func withoutParentsInTheManifestOnlyDirectRequirementsApply() throws {
        // The same file with the manifest that records no parents: `״ציילן` lists only
        // `״אסינכראן־באפעל`, so `configuration` and `validate()` stay Yiddish (today's silent
        // default, impl-w08 §3). This pins that the parents come from the manifest, not from a
        // built-in list.
        let file = try Self.transpile(
            """
            סטרוקטור ״ציילן: ״אסינכראן־באפעל {
                סטאטיש לאז קאנפיגוראציע = 1
                פונקציע באשטעטיק() {}
                פונקציע לויף() אסינכראן {}
            }

            """, try W09.manifest())
        W09.expectCodeLines(
            file,
            """
            struct ״ציילן: ״אסינכראן־באפעל {
                static let קאנפיגוראציע = 1
                func באשטעטיק() {}
                func run() async {}
            }

            """)
    }

    @Test func theManifestWithParentsLoadsAndKeepsEveryOtherEntry() throws {
        let plain = try W09.manifest()
        let refined = try W09.refinementManifest()
        #expect(refined.entries.count == plain.entries.count)
        #expect(refined.requirementFallbacks.map { fp($0.member) + fp($0.englishMember) }
            == plain.requirementFallbacks.map { fp($0.member) + fp($0.englishMember) })
    }

    @Test func aCycleOfParentsEnds() throws {
        // Command's parent becomes AsyncCommand (a cycle): a conformer of `״באפעל` reaches
        // AsyncCommand's `run()` and no longer Arguments' `validate()`.
        let text = try W09.refinementManifestText()
        let cyclic = text.replacingOccurrences(of: #"parents: ["Kit.Arguments"]"#, with: #"parents: ["Kit.AsyncCommand"]"#)
        #expect(cyclic != text, "the fixture line to change is there")
        let manifest = try BibliotekManifest.load(SourceText(text: cyclic, file: "cyclic.yaml"))
        let file = try Self.transpile(
            """
            סטרוקטור ״ב: ״באפעל {
                סטאטיש לאז קאנפיגוראציע = 1
                פונקציע לויף() אסינכראן {}
                פונקציע באשטעטיק() {}
            }

            """, manifest)
        W09.expectCodeLines(
            file,
            """
            struct ״ב: ״באפעל {
                static let configuration = 1
                func run() async {}
                func באשטעטיק() {}
            }

            """)
    }

    @Test func aRequirementReachedThroughAParentIsRenamedInAnExtensionToo() throws {
        let modeB = """
            סטרוקטור ״ב {}
            פארלענגערונג ״ב: ״אסינכראן־באפעל {
                סטאטיש בייטל קאנפיגוראציע: Int { 1 }
            }

            """
        let file = try Self.transpile(modeB, try W09.refinementManifest())
        W09.expectCodeLines(
            file,
            """
            struct ״ב {}
            extension ״ב: ״אסינכראן־באפעל {
                static var configuration: Int { 1 }
            }

            """)
        try W09.expectRoundTrip(modeB, dictionaries: try Self.dictionaries(try W09.refinementManifest()))
    }

    // MARK: (e) associated types in `where` clauses

    @Test func theWhereFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("where.gikh"))
        W09.expectCodeLines(file, try W09.text("where.expected"))
    }

    @Test func theWhereFixturesFallbackEntries() throws {
        let file = try Self.transpile(try W09.text("where.gikh"))
        #expect(
            W09.fallbackRows(file) == [
                W09.row(.fallback, 2, 93, 1, 62, "Index", "\u{05F4}אינדעקס"),
                W09.row(.fallback, 5, 53, 4, 40, "AllCases", "\u{05F4}אלע\u{05BE}פאלן"),
                W09.row(.fallback, 5, 62, 4, 50, "Index", "\u{05F4}אינדעקס"),
                W09.row(.fallback, 6, 79, 5, 56, "Index", "\u{05F4}אינדעקס"),
            ])
        #expect(W09.insertedRows(file) == [])
    }

    @Test func theWhereFixtureKeepsTheInvariantsAndRoundTrips() throws {
        let modeB = try W09.text("where.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB), modeB)
        try W09.expectRoundTrip(modeB, dictionaries: try Self.dictionaries())
    }

    @Test func aWhereClauseOverAProjectTypeOrANameTheFileDeclaresStaysYiddish() throws {
        let file = try Self.transpile(
            """
            סטרוקטור ״מיינס {}
            פונקציע א<ז: ״זאמלונג>(_ צ: ז) וואו ״מיינס.״אינדעקס == Int {}

            """)
        W09.expectCodeLines(
            file,
            """
            struct ״מיינס {}
            func א<ז: ״זאמלונג>(_ צ: ז) where ״מיינס.״אינדעקס == Int {}

            """)
        W09.expectNoRewrite(file)

        let declared = try Self.transpile(
            """
            טיפנאמען ״אינדעקס = Int
            פונקציע ב<ז: ״זאמלונג>(_ צ: ז) וואו ז.״אינדעקס == Int {}

            """)
        W09.expectCodeLines(
            declared,
            """
            typealias ״אינדעקס = Int
            func ב<ז: ״זאמלונג>(_ צ: ז) where ז.״אינדעקס == Int {}

            """)
        W09.expectNoRewrite(declared)
    }

    @Test func aMemberTypeThatIsNoRequirementTypeStaysYiddish() throws {
        // `״עלעמענט` is not in the manifest; `״זאמלונג` is a type entry without the requirement
        // context.
        let file = try Self.transpile(
            """
            פונקציע א<ז: ״זאמלונג>(_ צ: ז) וואו ז.״עלעמענט: ״זאמלונג, ז.״עלעמענט.״זאמלונג == Int {}

            """)
        W09.expectCodeLines(
            file,
            """
            func א<ז: ״זאמלונג>(_ צ: ז) where ז.״עלעמענט: ״זאמלונג, ז.״עלעמענט.״זאמלונג == Int {}

            """)
        W09.expectNoRewrite(file)
    }
}
