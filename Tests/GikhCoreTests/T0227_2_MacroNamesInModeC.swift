// Task 0227 (tests first; report: evidence/W11/0227-tests-report.md), part 2: B→C keeps the five macro names
// Yiddish, with no `fallback` source-map entry (the library now declares them, T0227_1); everything else about
// macros is as it is today.
//
// The dictionaries are the compiled ones, as `gikh to-hybrid` builds them (CompiledBibliotek.modeCDictionaries):
// dictionary 5 and the manifest of bibliotek/. Which change of them makes the red tests pass is named per test
// ("passes when"). The red tests pass only after the implementation has changed dictionary 5 (the entries of the five
// no longer name 0098 or 0100) and `gikh bridge --generate` has regenerated the compiled constants.
//
// RED at the head: the five names are written in English with a `macro` fallback row (`@State`, `@Observable`,
// `@Model`, `@Query`, `#Predicate`, and `sort` in `@Query(sort:)`). GREEN controls (pass at the head and must keep
// passing): `@main`, `Attribute`, `Relationship`, `Transient` and their arguments stay English with their rows; the
// members inside `#״פּרעדיקאַט { … }` stay English (`macro-argument` row); the English spelling written in Mode B is
// written as it is; `@״אָנפֿרעג(סאָרטירן: …)` falls back as today where the manifest has no Yiddish-labelled
// initializer; the round trip and `gikh verify`'s check are unchanged.
// Fixtures: Tests/Fixtures/T0227/btoc/.

import Foundation
import Testing
import GikhCore

@Suite struct T0227_2_MacroNamesInModeC {

    static let gikhPath = "/fixtures/t0227.gikh"

    static func dictionaries(manifest: BibliotekManifest? = nil) -> ModeCDictionaries {
        var dictionaries = CompiledBibliotek.modeCDictionaries(
            keywords: KeywordTable.compiled, fallbacks: CompiledBibliotek.fallbacks)
        if let manifest { dictionaries.bibliotek = manifest }
        return dictionaries
    }

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try BToC.transpile(modeB, gikhPath: gikhPath, dictionaries: dictionaries ?? Self.dictionaries())
    }

    /// `class english` of each fallback use, in order.
    static func rows(_ file: ModeCFile) -> [String] { file.fallbacks.map { "\($0.fallbackClass) \($0.english)" } }

    static func fixture(_ name: String) throws -> String {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/T0227/btoc/\(name)")
            .standardizedFileURL
        return try String(contentsOf: url, encoding: .utf8)
    }

    static let modeBState = "@״צושטאַנד פּריװאַט באַשטימען ק = 0\n"

    // MARK: 1. The five stay Yiddish, with no fallback

    /// Passes when dictionary 5 has no `State` entry (or one that keeps the Yiddish name).
    @Test func stateStaysYiddishWithNoFallbackEntry() throws {
        let file = try Self.transpile(Self.modeBState)
        W09.expectCodeLines(file, "@״צושטאַנד private var ק = 0\n")
        #expect(file.sourceMap.entries.filter { $0.kind == .fallback }.isEmpty, "\(file.sourceMap.entries.map(fp))")
        #expect(Self.rows(file) == [])
    }

    /// Passes when dictionary 5 has no `Observable` entry.
    @Test func observableStaysYiddish() throws {
        let file = try Self.transpile("@״באַאָבאַכטבאַר\nקלאַס ״ד { }\n")
        W09.expectCodeLines(file, "@״באַאָבאַכטבאַר\nclass ״ד { }\n")
        #expect(Self.rows(file) == [])
    }

    /// Passes when dictionary 5 has no `Model` entry. `@״אַטריבוט(.אײנציקאַרטיק)` inside it stays English (S3: the macro
    /// reads member attributes by name), with the two rows it has today.
    @Test func modelStaysYiddishAndItsMemberAttributesStayEnglish() throws {
        let modeB = "@״מאָדעל\nענדגילטיק קלאַס ״ב {\n    @״אַטריבוט(.אײנציקאַרטיק) באַשטימען נאָמען: ״שטריקל\n}\n"
        let file = try Self.transpile(modeB)
        // D-0179 item 6 (task 0214): the model and its stored property have ASCII names in Mode C, with the forwarder
        // and the alias; the rows of task 0214's own class are left out here (T0214_1 pins them).
        W09.expectCodeLines(
            file,
            "@״מאָדעל\nfinal class Y_gs_b {\n    @Attribute(.unique) var name: ״שטריקל; var נאָמען: ״שטריקל { get { name } set { name = newValue } }\n}; typealias ״ב = Y_gs_b\n"
        )
        #expect(Self.rows(file).filter { !$0.hasPrefix("model-name ") } == ["macro Attribute", "macro-argument unique"])
    }

    /// Passes when dictionary 5 has no `Predicate` entry; the members stay English as today (E14).
    @Test func predicateKeepsItsNameAndItsMembersStayEnglish() throws {
        let modeB = "לאז פ = #״פּרעדיקאַט<״בוך> { בוך אין בוך.בלײַביק־מאָדעל־אי״ד == אי }\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "לאז פ = #״פּרעדיקאַט<״בוך> { בוך in בוך.persistentModelID == אי }\n")
        #expect(Self.rows(file) == ["macro-argument persistentModelID"])
        let row = try #require(file.fallbacks.first)
        #expect(row.fallbackClass == "macro-argument" && row.task == "0100", "\(row)")
    }

    /// Passes when dictionary 5 has no `Query` entry for the plain attribute.
    @Test func queryWithoutArgumentsStaysYiddish() throws {
        let file = try Self.transpile("@״אָנפֿרעג פּריװאַט באַשטימען ה: [״עטיקעט]\n")
        W09.expectCodeLines(file, "@״אָנפֿרעג private var ה: [״עטיקעט]\n")
        #expect(Self.rows(file) == [])
    }

    // MARK: 2. `@״אָנפֿרעג(סאָרטירן: …)`: Yiddish only where the library has the matching initializer (S2)

    static let modeBQuerySort = "@״אָנפֿרעג(סאָרטירן: /״עטיקעט.נאָמען) פּריװאַט באַשטימען ע: [״עטיקעט]\n"

    /// The compiled manifest has `SwiftData.Query` `init(filter:sort:order:transaction:)` →
    /// `(פֿילטרירן:סאָרטירן:סדר:טראַנזאַקציע:)`: the name and the label stay Yiddish. Passes when dictionary 5 no
    /// longer has `Query(sort:)` (or the rule reads the manifest and finds the initializer).
    @Test func querySortStaysYiddishWhereTheLibraryHasTheLabelledInitializer() throws {
        let manifest = CompiledBibliotek.manifest
        #expect(
            manifest.entries.contains { $0.namespace.path == "SwiftData.Query" && $0.english.text.hasPrefix("init(filter:sort:") },
            "the compiled manifest has no Query initializer with `sort`")
        let file = try Self.transpile(Self.modeBQuerySort)
        W09.expectCodeLines(file, "@״אָנפֿרעג(סאָרטירן: \\״עטיקעט.נאָמען) private var ע: [״עטיקעט]\n")
        #expect(Self.rows(file) == [])
    }

    /// Control. With the Yiddish-labelled initializers taken out of the manifest, the expansion would call
    /// `.init(סאָרטירן: …)` on a library that lacks it: the use falls back as today (`@Query(sort:)`, the two `macro`
    /// rows of task 0098). Must pass at the head and after.
    @Test func querySortFallsBackWhereTheLibraryHasNoLabelledInitializer() throws {
        var manifest = CompiledBibliotek.manifest
        manifest.entries.removeAll { $0.namespace.path == "SwiftData.Query" && $0.english.text.hasPrefix("init(") }
        let file = try Self.transpile(Self.modeBQuerySort, dictionaries: Self.dictionaries(manifest: manifest))
        W09.expectCodeLines(file, "@Query(sort: \\״עטיקעט.נאָמען) private var ע: [״עטיקעט]\n")
        #expect(Self.rows(file) == ["macro Query", "macro sort"])
    }

    // MARK: 3. Out of scope: unchanged (controls)

    static let modeBOutOfScope =
        "ענדגילטיק קלאַס ״ב {\n    @״דורכגײענדיק באַשטימען א: ״בול = פֿאַלש\n"
        + "    @״באַציִונג(אױסמעקן־כּלל: .קאַסקאַד, אומגעקערט: /״בוך.מחבר) באַשטימען ביכער: [״בוך] = []\n}\n"
        + "@הױפּט\nסטרוקטור ״אַפּ { }\n"

    /// Control: `@main`, `Transient`, `Relationship` and the arguments `cascade`, `deleteRule`, `inverse`.
    @Test func attributeRelationshipTransientAndMainStayEnglishWithTheirRows() throws {
        let file = try Self.transpile(Self.modeBOutOfScope)
        W09.expectCodeLines(
            file,
            "final class ״ב {\n    @Transient var א: ״בול = false\n"
                + "    @Relationship(deleteRule: .cascade, inverse: \\״בוך.מחבר) var ביכער: [״בוך] = []\n}\n"
                + "@main\nstruct ״אַפּ { }\n")
        #expect(
            Self.rows(file) == [
                "macro Transient", "macro Relationship", "macro deleteRule", "macro-argument cascade", "macro inverse",
                "macro main",
            ])
        #expect(file.fallbacks.map(\.task) == ["0098", "0098", "0098", "0098", "0098", "0098"])
    }

    /// Control: a sixth macro (here `Transient`, which is in dictionary 5 and not in the five) still falls back, and a
    /// file's own declaration named like it does not stop that: the rule of today is kept.
    @Test func aMacroOutsideTheFiveStillFallsBackEvenWhenTheFileDeclaresTheName() throws {
        let file = try Self.transpile("סטרוקטור ״דורכגײענדיק { }\n@״דורכגײענדיק באַשטימען א: ״בול = פֿאַלש\n")
        W09.expectCodeLines(file, "struct ״דורכגײענדיק { }\n@Transient var א: ״בול = false\n")
        #expect(Self.rows(file) == ["macro Transient"])
    }

    /// Control: the English spelling written in Mode B is written as it is, no row (as today).
    @Test func theEnglishSpellingInModeBIsHandledAsToday() throws {
        let modeB = "@State פּריװאַט באַשטימען ק = 0\n@Observable קלאַס ״ד { }\n"
            + "@Query(sort: /״עטיקעט.נאָמען) פּריװאַט באַשטימען ע: [״עטיקעט]\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(
            file, "@State private var ק = 0\n@Observable class ״ד { }\n@Query(sort: \\״עטיקעט.נאָמען) private var ע: [״עטיקעט]\n")
        #expect(Self.rows(file) == [])
    }

    // MARK: 4. A file's own declaration of one of the five names

    /// Passes when the five are no longer in dictionary 5: a file that declares its own `״צושטאַנד` and uses
    /// `@״צושטאַנד` gets the attribute as written, its own. At the head B→C rewrites the use to `@State` whatever the
    /// file declares (a silent change of meaning), which is the red line.
    @Test func aFilesOwnStateIsNotRewrittenToTheLibrarys() throws {
        let modeB = "סטרוקטור ״צושטאַנד { }\nסטרוקטור ״ו {\n    @״צושטאַנד פּריװאַט באַשטימען ק = 0\n}\n"
        let file = try Self.transpile(modeB)
        W09.expectCodeLines(file, "struct ״צושטאַנד { }\nstruct ״ו {\n    @״צושטאַנד private var ק = 0\n}\n")
        #expect(Self.rows(file) == [])
    }

    // MARK: 5. All five in one file: the code, the rows, the report before and after

    static let report = "all-five.gikh"

    @Test func theFixtureWithAllFiveIsWrittenAsExpected() throws {
        let file = try Self.transpile(try Self.fixture("all-five.gikh"))
        W09.expectCodeLines(file, try Self.fixture("all-five.expected"))
        // D-0179 item 6 (task 0214): the renames of the model's names are fallback entries of their own class.
        #expect(
            file.fallbacks.filter { $0.fallbackClass != "model-name" }.map(\.english)
                == ["Attribute", "unique", "Transient", "persistentModelID", "main"])
    }

    @Test func theFallbackReportLosesTheMacroRowsOfTheFiveAndNothingElseMoves() throws {
        let file = try Self.transpile(try Self.fixture("all-five.gikh"))
        // D-0179 item 6 (task 0214): the rows of the model names' own class are not task 0227's.
        let text = FallbackReport.render([(path: Self.report, fallbacks: file.fallbacks.filter { $0.fallbackClass != "model-name" })])
        expectBytes(text, try Self.fixture("all-five.report.after.tsv"), "fallback report")
    }

    /// Control, on the two fixture files alone: `after` is `before` (the report at the head) without the `macro` rows
    /// of `Model`, `Observable`, `State`, `Query` (twice), `sort` and `Predicate`, in order, with every other row
    /// byte for byte (line, column, class, task, texts). Keeps the expected report from drifting.
    @Test func theExpectedReportIsTheReportOfTheHeadWithOnlyThoseRowsRemoved() throws {
        let before = try Self.fixture("all-five.report.before.tsv").split(separator: "\n").map(String.init)
        let after = try Self.fixture("all-five.report.after.tsv").split(separator: "\n").map(String.init)
        let gone: Set<String> = ["Model", "Observable", "State", "Query", "sort", "Predicate"]
        let kept = before.filter { row in
            let fields = row.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            return !(fields[3] == "macro" && gone.contains(fields[5]))
        }
        #expect(before.count == 12)
        #expect(after.count == 5)
        #expect(kept.map { Array($0.utf8) } == after.map { Array($0.utf8) })
    }

    // MARK: 6. Round trip and verify (controls)

    static func formatted(_ modeB: String) throws -> String {
        try ModeBFormatter.format(modeB, spellings: .none).text
    }

    /// Control: C→B of B→C's output gives the formatted Mode B back, byte for byte, with the five Yiddish in Mode C
    /// (today they come back from their fallback rows; after, they were never changed).
    @Test func cToBGivesBackTheFileWithAllFive() throws {
        let formatted = try Self.formatted(try Self.fixture("all-five.gikh"))
        let file = try Self.transpile(formatted)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: KeywordTable.compiled)
        expectBytes(back, formatted, "B→C→B")
    }

    /// Control: `gikh verify`'s check (formatted, and B→C→B equal) has no problem on the file with all five.
    @Test func verifyHasNothingToReportOnTheFileWithAllFive() throws {
        let formatted = try Self.formatted(try Self.fixture("all-five.gikh"))
        let verifier = Verifier(
            keywords: KeywordTable.compiled, spellings: .none, fallbacks: CompiledBibliotek.fallbacks)
        #expect(verifier.verify(formatted, gikhPath: Self.gikhPath).map(\.message) == [])
    }
}
