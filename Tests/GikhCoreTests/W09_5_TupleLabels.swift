// W09 P11 (Q8): tuple labels declared by frameworks (`offset` and `element` of `enumerated()`).
// A typealias cannot rename a tuple label, so B→C writes the English label. New fallback class
// `tuple-label`. Rules (evidence/W09/btoc-tests-report.md §3.5):
//  * dictionary 5's new section `tuple-labels:` (`{english, yiddish, task}`, namespace
//    `#tuple-label`);
//  * written in English: a key-path property component (`/.פאררוקונג` → `\.offset`), and the name
//    of a member access with a base that is not called (`ז[0].עלעמענט` → `.element`); one
//    `fallback` entry each;
//  * not: a member access that is called (`פ.פאררוקונג(רוחב: 1)`, the wrapped modifier), an
//    implicit member expression without a base (`.עלעמענט`), the word anywhere else;
//  * nothing in a file that declares the name itself (a property, a variable, a parameter, a
//    tuple element label);
//  * nothing when dictionary 2 has a non-callable entry (a `var`, a `case` or a type) with that
//    Yiddish base name: the access could be that member;
//  * C→B restores it.

import Testing
import GikhCore

@Suite struct W09_5_TupleLabels {

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try dictionaries ?? W09.dictionaries())
    }

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("tuple-label.gikh"))
        W09.expectCodeLines(file, try W09.text("tuple-label.expected"))
    }

    @Test func everyLabelHasOneFallbackEntry() throws {
        let file = try Self.transpile(try W09.text("tuple-label.gikh"))
        #expect(
            W09.fallbackRows(file) == [
                W09.row(.fallback, 4, 28, 3, 22, "offset", "פאררוקונג"),
                W09.row(.fallback, 6, 18, 5, 16, "element", "עלעמענט"),
            ])
        #expect(W09.insertedRows(file) == [])
    }

    @Test func theFixtureKeepsTheInvariantsAndRoundTrips() throws {
        let modeB = try W09.text("tuple-label.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB), modeB)
        try W09.expectRoundTrip(modeB, dictionaries: try W09.dictionaries())
    }

    @Test func callsAndImplicitMembersStayYiddish() throws {
        let file = try Self.transpile(
            """
            פונקציע ל(_ פ: ״פענצטער) {
                _ = פ.פאררוקונג(רוחב: 1)
                _ = פ.עלעמענט()
                לאז א: ״אקס = .עלעמענט
                _ = פאררוקונג
            }

            """)
        W09.expectCodeLines(
            file,
            """
            func ל(_ פ: ״פענצטער) {
                _ = פ.פאררוקונג(רוחב: 1)
                _ = פ.עלעמענט()
                let א: ״אקס = .עלעמענט
                _ = פאררוקונג
            }

            """)
        W09.expectNoRewrite(file)
    }

    @Test func aFileThatDeclaresTheNameKeepsIt() throws {
        let file = try Self.transpile(
            """
            לאז ט: (פאררוקונג: Int, ב: Int) = (1, 2)
            לאז ו = ט.פאררוקונג
            סטרוקטור ״ז { בייטל עלעמענט = 0 }
            לאז ק = /״ז.עלעמענט
            לאז ע = ״ז().עלעמענט

            """)
        W09.expectCodeLines(
            file,
            """
            let ט: (פאררוקונג: Int, ב: Int) = (1, 2)
            let ו = ט.פאררוקונג
            struct ״ז { var עלעמענט = 0 }
            let ק = \\״ז.עלעמענט
            let ע = ״ז().עלעמענט

            """)
        W09.expectNoRewrite(file)
    }

    @Test func aNonCallableDictionaryTwoMemberOfThatNameKeepsIt() throws {
        var manifest = try W09.manifest()
        manifest.entries.append(
            ManifestEntry(
                namespace: Namespace("Kit.Window"), english: try Signature(parsing: "position"),
                yiddish: try Signature(parsing: "פאררוקונג"), kind: .variable, generic: nil, fallback: []))
        let file = try Self.transpile(
            try W09.text("tuple-label.gikh"), dictionaries: try W09.dictionaries(manifest: manifest))
        #expect(W09.fallbackRows(file) == [W09.row(.fallback, 6, 18, 5, 16, "element", "עלעמענט")])
        let code = W09.codeLines(file)
        #expect(code.count == 6)
        if code.count == 6 { expectScalars(code[2], "    let ק = ז.מאפע(\\.פאררוקונג)", "the key path stays") }
    }

    @Test func withoutTheSectionNothingChanges() throws {
        let file = try W09.transpile(
            try W09.text("tuple-label.gikh"), dictionaries: try W09.dictionariesWithoutNewSections())
        W09.expectNoRewrite(file)
    }
}
