// Task 0214, implementation lane: tests of the choices the implementation made where the locked suite T0214_1 and
// the store script leave a point open (report: evidence/W09/0214-impl-report.md; decision D-0183). Not locked by
// this lane. B→C runs in process with the compiled dictionaries (as `gikh to-hybrid` builds them), with or without the
// target's facts.
//  * where the ASCII name comes from: the names table, then the lexicon's English reading, then the fixed spelling;
//    a clash (ignoring case) falls back to the fixed spelling; the fixed spelling itself;
//  * the alias after the closing brace, with the class's access; the forwarder with the property's modifiers;
//  * a type that names a model is ASCII, an expression keeps the alias, a key path's root only inside SwiftData;
//  * what is not persisted; the model's own initializer (bare names too); a predicate's member of an unknown base;
//  * the report rows (class `model-name`, task 0214, the names inside the inserted texts); the facts lines; the map.

import Foundation
import Testing
import GikhCore

@Suite struct T0214_2_ImplementationChoices {

    static let gikhPath = "/fixtures/t0214-impl.gikh"

    static func formatted(_ modeB: String) throws -> String { try ModeBFormatter.format(modeB, spellings: .none).text }

    static func dictionaries(naming: ModelNaming? = nil) -> ModeCDictionaries {
        var dictionaries = CompiledBibliotek.modeCDictionaries(keywords: KeywordTable.compiled, fallbacks: CompiledBibliotek.fallbacks)
        if let naming { dictionaries.modelNaming = naming }
        return dictionaries
    }

    /// The project's names table of `yaml` (only the `names:` entries) for module `Library`.
    static func naming(_ names: String, lexicon: ModelNaming.LexiconSource = .compiled) throws -> ModelNaming {
        let map = try ProjectDictionary.load(SourceText(text: "format: 1\nnames:\n" + names, file: "לעקסיקאן.yaml"))
        return ModelNaming(project: map.entries, module: "Library", lexicon: lexicon)
    }

    /// B→C of one formatted file, with the facts of the files given (all of them, the first one converted).
    static func convert(_ sources: [String], naming: ModelNaming? = nil) throws -> (file: ModeCFile, modeB: String, facts: TargetFacts) {
        let texts = try sources.map(formatted)
        var dictionaries = Self.dictionaries(naming: naming)
        let facts = try TargetFacts.scan(texts.enumerated().map { ("/fixtures/f\($0.offset).gikh", $0.element) }, dictionaries: dictionaries)
        dictionaries.targetFacts = facts
        dictionaries.hasTargetFacts = true
        return (try BToC.transpile(texts[0], gikhPath: gikhPath, dictionaries: dictionaries), texts[0], facts)
    }

    static func code(_ file: ModeCFile) -> String { String(file.text.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)[1]) }

    static func expectContains(_ code: String, _ fragments: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        for fragment in fragments {
            #expect(code.range(of: fragment, options: .literal) != nil, "Mode C lacks: \(fragment)\n--- Mode C\n\(code)", sourceLocation: sourceLocation)
        }
    }

    static func roundTrip(_ result: (file: ModeCFile, modeB: String, facts: TargetFacts), sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
        let back = try CToB.transpile(result.file.text, sourceMap: result.file.sourceMap, keywords: KeywordTable.compiled)
        #expect(Array(back.unicodeScalars) == Array(result.modeB.unicodeScalars), "B→C→B\n\(back)", sourceLocation: sourceLocation)
    }

    static let book = """
        אימפּאָרט ״גיך־דאַטן
        @״מאָדעל
        ענדגילטיק קלאַס ״בוך {
            באַשטימען טיטל: ״שטריקל
            באַשטימען זײַט־צאָל: ״גאַנץ
        }

        """

    // MARK: 1. Where the ASCII name comes from

    /// Without a names table the lexicon's English reading is used (the name B→A would write).
    @Test func withoutANamesTableTheLexiconsEnglishIsUsed() throws {
        let result = try Self.convert([Self.book])
        Self.expectContains(
            Self.code(result.file),
            ["final class Book {", "var title: ״שטריקל; var טיטל:", "var pageCount: ״גאַנץ; var זײַט־צאָל:", "}; typealias ״בוך = Book"])
    }

    /// The names table wins over the lexicon.
    @Test func theNamesTableWinsOverTheLexicon() throws {
        let naming = try Self.naming(
            "  - {namespace: Library, english: Volume, yiddish: ״בוך}\n  - {namespace: Library.Volume, english: heading, yiddish: טיטל}\n")
        let code = Self.code(try Self.convert([Self.book], naming: naming).file)
        Self.expectContains(code, ["final class Volume {", "var heading: ״שטריקל; var טיטל:", "var pageCount: ״גאַנץ;"])
    }

    /// Without the names table and the lexicon: the fixed spelling, exactly.
    @Test func theFixedSpellingIsOneCodePerScalarJoinedByUnderscores() throws {
        let code = Self.code(try Self.convert([Self.book], naming: ModelNaming()).file)
        Self.expectContains(
            code,
            [
                "final class Y_gs_b_u_kf {", "var y_t_y_t_l: ״שטריקל; var טיטל: ״שטריקל { get { y_t_y_t_l } set { y_t_y_t_l = newValue } }",
                "var y_z_ey_pt_t_mk_ts_a_km_l: ״גאַנץ;", "}; typealias ״בוך = Y_gs_b_u_kf",
            ])
    }

    /// Two properties whose names would differ only in case get the fixed spelling, both (SQLite ignores case).
    @Test func namesThatClashIgnoringCaseBothFallBackToTheFixedSpelling() throws {
        let naming = try Self.naming(
            "  - {namespace: Library.Book, english: Title, yiddish: טיטל}\n  - {namespace: Library.Book, english: title, yiddish: זײַט־צאָל}\n")
        let code = Self.code(try Self.convert([Self.book], naming: naming).file)
        Self.expectContains(code, ["var y_t_y_t_l: ״שטריקל;", "var y_z_ey_pt_t_mk_ts_a_km_l: ״גאַנץ;"])
    }

    // MARK: 2. The alias and the forwarder

    @Test func theAliasFollowsTheClosingBraceWithTheClassesAccess() throws {
        let modeB = "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nעפֿנטלעך ענדגילטיק קלאַס ״בוך {\n    עפֿנטלעך באַשטימען טיטל: ״שטריקל\n}\n"
        let result = try Self.convert([modeB])
        Self.expectContains(
            Self.code(result.file),
            [
                "public final class Book {\n",
                "    public var title: ״שטריקל; public var טיטל: ״שטריקל { get { title } set { title = newValue } }\n",
                "}; public typealias ״בוך = Book\n",
            ])
        try Self.roundTrip(result)
    }

    @Test func theForwarderCopiesThePropertysModifiersAndTheDefaultStaysOnTheStoredProperty() throws {
        let modeB = "אימפּאָרט ״גיך־דאַטן\n@״מאָדעל\nענדגילטיק קלאַס ״בוך {\n    פּריװאַט באַשטימען טיטל: ״שטריקל = ⁨\"x\"⁩\n}\n"
        let result = try Self.convert([modeB])
        Self.expectContains(
            Self.code(result.file),
            ["    private var title: ״שטריקל = \"x\"; private var טיטל: ״שטריקל { get { title } set { title = newValue } }\n"])
        try Self.roundTrip(result)
    }

    // MARK: 3. Type positions and key-path roots

    @Test func aTypeNamingTheModelIsAsciiAndAnExpressionKeepsTheAlias() throws {
        let modeB = Self.book + "פֿונקציע א(ב: ״בוך) -> [״בוך] {\n    לאָז ט = ״בוך.זיך\n    צוריק [״בוך(), ב]\n}\n"
        Self.expectContains(Self.code(try Self.convert([modeB]).file), ["func א(ב: Book) -> [Book] {", "let ט = ״בוך.self", "return [״בוך(), ב]"])
    }

    @Test func aKeyPathsRootIsAsciiOnlyWhereSwiftDataReadsTheKeyPath() throws {
        let modeB = Self.book + "לאָז ק = /״בוך.טיטל\nלאָז ס = ״סאָרטירן־באַשרײַבער(/״בוך.טיטל)\n"
        Self.expectContains(Self.code(try Self.convert([modeB]).file), ["let ק = \\״בוך.טיטל", "״סאָרטירן־באַשרײַבער(\\Book.title)"])
    }

    // MARK: 4. Not persisted

    // A property without a type annotation is refused with a message (the review's finding F1); the others are left as they are.
    @Test func aLetAStaticAPropertyWithoutATypeAndTwoBindingsAreLeftAsTheyAre() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                לאָז קאָד: ״שטריקל = ⁨"k"⁩
                סטאַטיש באַשטימען צאָל: ״גאַנץ = 0
                באַשטימען זײַט־צאָל = 0
                באַשטימען א: ״גאַנץ = 0, ב: ״גאַנץ = 0
            }

            """
        let code = Self.code(try Self.convert([modeB]).file)
        Self.expectContains(
            code, ["    let קאָד: ״שטריקל = \"k\"\n", "    static var צאָל: ״גאַנץ = 0\n", "    var זײַט־צאָל = 0; #error(\"a stored property of a SwiftData model needs a type annotation", "    var א: ״גאַנץ = 0, ב: ״גאַנץ = 0\n"])
        #expect(code.range(of: "; var ", options: .literal) == nil, "\(code)")
    }

    // MARK: 5. The model's own initializer

    @Test func aBareNameInTheModelsInitializerIsAsciiUnlessALocalOrParameterHasIt() throws {
        let modeB = """
            אימפּאָרט ״גיך־דאַטן
            @״מאָדעל
            ענדגילטיק קלאַס ״בוך {
                באַשטימען טיטל: ״שטריקל
                באַשטימען זײַט־צאָל: ״גאַנץ
                שאַפֿן(ט: ״שטריקל, זײַט־צאָל: ״גאַנץ) {
                    טיטל = ט
                    זיך.זײַט־צאָל = זײַט־צאָל
                }
            }

            """
        let result = try Self.convert([modeB])
        Self.expectContains(Self.code(result.file), ["        title = ט\n", "        self.pageCount = זײַט־צאָל\n"])
        try Self.roundTrip(result)
    }

    // MARK: 6. A predicate's member whose base is not known

    static let twoModels = """
        אימפּאָרט ״גיך־דאַטן
        @״מאָדעל
        ענדגילטיק קלאַס ״מחבר {
            באַשטימען נאָמען: ״שטריקל
        }
        @״מאָדעל
        ענדגילטיק קלאַס ״עטיקעט {
            באַשטימען נאָמען: ״שטריקל
        }

        """

    /// With one ASCII name for the Yiddish name in every model it is used; with two, only a known base gets one.
    @Test func aMemberOfAnUnknownBaseIsRenamedOnlyWhenEveryModelGivesTheSameName() throws {
        let use = "פֿונקציע א(ז: ״מחבר) {\n    לאָז פ = #״פּרעדיקאַט<״עטיקעט> { ע אין ע.נאָמען == ז.נאָמען }\n}\n"
        let same = Self.code(try Self.convert([Self.twoModels + use]).file)
        Self.expectContains(same, ["{ ע in ע.name == ז.name }"])
        let naming = try Self.naming("  - {namespace: Library.Tag, english: label, yiddish: נאָמען}\n  - {namespace: Library, english: Tag, yiddish: ״עטיקעט}\n")
        let different = Self.code(try Self.convert([Self.twoModels + use], naming: naming).file)
        Self.expectContains(different, ["{ ע in ע.label == ז.נאָמען }"])
    }

    // MARK: 7. The report, the facts, the map

    @Test func theRowsHaveTheirOwnClassAndTaskAndNameTheEnglishInsideTheInsertedTexts() throws {
        let file = try Self.convert([Self.book]).file
        let rows = file.fallbacks.filter { $0.fallbackClass == "model-name" }
        #expect(rows.allSatisfy { $0.task == "0214" })
        let title = rows.filter { $0.yiddish == "טיטל" }.map(\.english)
        #expect(title == ["title", "title", "title", "newValue"], "\(title)")
        let book = rows.filter { $0.yiddish == "״בוך" }.map { "\($0.line) \($0.english)" }
        #expect(book == ["3 Book", "6 Book"], "\(book)")
    }

    @Test func theFactsCarryTheModelsAndReadBack() throws {
        let facts = try Self.convert([Self.book]).facts
        #expect(facts.models == [TargetFacts.Model(yiddish: "״בוך", ascii: "Book")])
        #expect(
            facts.modelProperties == [
                TargetFacts.ModelProperty(model: "״בוך", yiddish: "טיטל", ascii: "title", type: "״שטריקל"),
                TargetFacts.ModelProperty(model: "״בוך", yiddish: "זײַט־צאָל", ascii: "pageCount", type: "״גאַנץ"),
            ])
        #expect(facts.text.hasSuffix("model\t״בוך\tBook\nmodel-property\t״בוך\tטיטל\ttitle\t״שטריקל\nmodel-property\t״בוך\tזײַט־צאָל\tpageCount\t״גאַנץ\n"))
        #expect(try TargetFacts.parse(facts.text) == facts)
    }

    /// The forwarder and the alias are each one `text` entry with an empty Mode B text.
    @Test func theInsertedTextsAreOneMapEntryEach() throws {
        let file = try Self.convert([Self.book]).file
        let inserted = file.sourceMap.entries.filter { $0.gikhText.isEmpty }
        #expect(inserted.map(\.kind) == [.text, .text, .text], "\(inserted)")
        #expect(inserted.map(\.swiftText).last == "; typealias ״בוך = Book")
    }
}
