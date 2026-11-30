// W09 P9 (Q7): the compiler's `subscript(keyPath:)`. Every type has it and no wrapper can add a
// Yiddish one, so B→C writes the English label. New fallback class `builtin-label`. Rules
// (evidence/W09/btoc-tests-report.md §3.3):
//  * dictionary 5's new section `builtin-labels:` lists the label (`{english: keyPath, yiddish: …,
//    task: …}`), loaded into namespace `#builtin-label`;
//  * a subscript call (`x[…]`) with exactly one argument whose label is that Yiddish word gets the
//    English label, one `fallback` entry per label;
//  * not: a subscript call with more arguments or another label, a function call's label, a key
//    path component or a member with that name, and nothing in a file that declares a subscript
//    whose first parameter has that label (the project's own subscript);
//  * C→B restores it.

import Testing
import GikhCore

@Suite struct W09_3_BuiltinLabel {

    static func transpile(_ modeB: String) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try W09.dictionaries())
    }

    @Test func dictionaryFiveHasTheBuiltinLabel() throws {
        let entries = try W09.dictionary5().filter { $0.entry.namespace.path == "#builtin-label" }
        #expect(entries.map { fp($0.entry.english.text) + fp($0.entry.yiddish.text) + fp($0.task) }
            == [fp("keyPath") + fp("שליסל\u{05BE}וועג") + fp("9102")])
    }

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("builtin-label.gikh"))
        W09.expectCodeLines(file, try W09.text("builtin-label.expected"))
    }

    @Test func everyLabelHasOneFallbackEntry() throws {
        let file = try Self.transpile(try W09.text("builtin-label.gikh"))
        #expect(
            W09.fallbackRows(file) == [
                W09.row(.fallback, 3, 20, 2, 18, "keyPath", "שליסל\u{05BE}וועג"),
                W09.row(.fallback, 4, 37, 3, 28, "keyPath", "שליסל\u{05BE}וועג"),
                W09.row(.fallback, 4, 55, 3, 48, "keyPath", "שליסל\u{05BE}וועג"),
            ])
        #expect(W09.insertedRows(file) == [])
    }

    @Test func theFixtureKeepsTheInvariantsAndRoundTrips() throws {
        let modeB = try W09.text("builtin-label.gikh")
        W09.expectMapInvariants(try Self.transpile(modeB), modeB)
        try W09.expectRoundTrip(modeB, dictionaries: try W09.dictionaries())
    }

    @Test func otherPlacesOfTheWordStayYiddish() throws {
        let file = try Self.transpile(
            """
            פונקציע ג(_ ר: [Int], _ ק: Int) {
                _ = ר[שליסל־וועג: ק, צו: 1]
                _ = ר[צו: ק]
                _ = ר[ק]
                _ = ה(שליסל־וועג: ק)
                _ = ר.שליסל־וועג
                _ = /״ז.שליסל־וועג
            }

            """)
        W09.expectCodeLines(
            file,
            """
            func ג(_ ר: [Int], _ ק: Int) {
                _ = ר[שליסל־וועג: ק, צו: 1]
                _ = ר[צו: ק]
                _ = ר[ק]
                _ = ה(שליסל־וועג: ק)
                _ = ר.שליסל־וועג
                _ = \\״ז.שליסל־וועג
            }

            """)
        W09.expectNoRewrite(file)
    }

    @Test func aFileThatDeclaresSuchASubscriptKeepsTheLabel() throws {
        let file = try Self.transpile(
            """
            סטרוקטור ״טאבעלע {
                אינדעקסירונג(שליסל־וועג ק: Int) -> Int { ק }
            }
            לאז ו = ״טאבעלע()[שליסל־וועג: 1]

            """)
        W09.expectCodeLines(
            file,
            """
            struct ״טאבעלע {
                subscript(שליסל־וועג ק: Int) -> Int { ק }
            }
            let ו = ״טאבעלע()[שליסל־וועג: 1]

            """)
        W09.expectNoRewrite(file)
    }

    @Test func withoutTheSectionNothingChanges() throws {
        // Guard: today's dictionary 5 has no `builtin-labels:`.
        let file = try W09.transpile(
            try W09.text("builtin-label.gikh"), dictionaries: try W09.dictionariesWithoutNewSections())
        W09.expectNoRewrite(file)
    }
}
