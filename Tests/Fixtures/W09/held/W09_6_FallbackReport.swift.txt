// HELD (W09 P12, the fallback report): move to Tests/GikhCoreTests/W09_6_FallbackReport.swift when
// the API below exists, and add its count (9) to scripts/test-counts/. Fixtures:
// Tests/Fixtures/W09/report.gikh, report.expected (Mode C code lines), report.expected.tsv (the
// report). This suite needs tasks 0093 and 0094 (B→C's `override` and `enum-case-pattern`, D-0071)
// as well as P7–P11; the report fixture has one token of each of those classes.
// Rules: evidence/W09/btoc-tests-report.md §3.6.
//
// ASSUMED API (new; nothing existing changes):
//
//     /// One English fallback token B→C wrote: one per `fallback` source-map entry, in the same order.
//     public struct FallbackUse: Hashable, Sendable {
//         /// The Mode B position of the token (`SourceMapEntry.gikhLine`/`gikhColumn`: 1-based,
//         /// the column in Unicode scalars). An inserted label (empty `gikhText`) has the position
//         /// of the parameter name it was inserted before.
//         public var line: Int
//         public var column: Int
//         /// `requirement`, `override`, `enum-case-pattern`, `variadic`, `macro`, `macro-argument`,
//         /// `selector`, `attribute`, `builtin-label` or `tuple-label`.
//         public var fallbackClass: String
//         /// The task id that tracks it (below).
//         public var task: String
//         /// The Mode C text (`SourceMapEntry.swiftText`).
//         public var english: String
//         /// The Mode B text (`gikhText`); for an inserted label, the Mode B parameter name it
//         /// stands before (the Yiddish label, written once in Mode B).
//         public var yiddish: String
//         public init(line: Int, column: Int, fallbackClass: String, task: String, english: String, yiddish: String)
//     }
//     extension ModeCFile {
//         /// Stored; the `init` gains a last parameter `fallbacks: [FallbackUse] = []`.
//         public var fallbacks: [FallbackUse] { get }
//     }
//     public enum FallbackReport {
//         /// The TSV `gikh to-hybrid … --fallback-report <file.tsv>` writes: one line per use,
//         /// `file⟶line⟶column⟶class⟶task⟶english⟶yiddish` + `\n`, no header; rows sorted by the
//         /// file path's UTF-8 bytes, then line, then column (the order within one file is
//         /// otherwise kept); every field escaped as in the source map (`\\`, `\t`, `\n`, `\r`).
//         /// No uses: the empty text.
//         public static func render(_ files: [(path: String, fallbacks: [FallbackUse])]) -> String
//     }
//
// The task of each class: `requirement` from a dictionary-2 entry, `override`,
// `enum-case-pattern`, `variadic`: the manifest's `fallbackTasks` for that class; `requirement`
// from a fallback-table entry (no manifest, or a project's `gikh-fallbacks.yaml`): that entry's
// `task`; `macro`, `macro-argument` (members written in English inside an `arguments: english`
// macro's arguments), `selector`, `attribute`, `builtin-label`, `tuple-label`: the dictionary-5
// entry's `task` (for `macro-argument`, the macro's). P8's spelled-out bindings are not
// fallbacks and have no row. The CLI (`gikh to-hybrid <paths>… -o <dir> --fallback-report
// <file.tsv>`) writes `render` of every converted Mode B input, `file` = the `.gikh` path as given
// to B→C (the `gikhPath` of its source map); a Mode C input copied through has no rows. The
// source-map format does not change.

import Testing
import GikhCore

@Suite struct W09_6_FallbackReport {

    static func transpile(_ modeB: String, dictionaries: ModeCDictionaries? = nil) throws -> ModeCFile {
        try W09.transpile(modeB, dictionaries: try dictionaries ?? W09.dictionaries())
    }

    /// Every use matches the `fallback` map entry at its index: same Mode B position, english =
    /// swiftText, yiddish = gikhText, or for an inserted label the Mode B word at that position.
    static func expectUsesMatchTheMap(
        _ file: ModeCFile, _ modeB: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let entries = file.sourceMap.entries.filter { $0.kind == .fallback }
        #expect(file.fallbacks.count == entries.count, "one use per fallback entry", sourceLocation: sourceLocation)
        let bLines = W09.lines(modeB).map { Array($0.unicodeScalars) }
        for (use, entry) in zip(file.fallbacks, entries) {
            let what = W09.render(entry)
            #expect(use.line == entry.gikhLine && use.column == entry.gikhColumn, "\(what): position",
                    sourceLocation: sourceLocation)
            expectScalars(use.english, entry.swiftText, "\(what): english", sourceLocation: sourceLocation)
            if entry.gikhText.isEmpty {
                let line = bLines[entry.gikhLine - 1]
                let word = line[(entry.gikhColumn - 1)...].prefix { $0 != " " && $0 != ":" && $0 != ")" }
                expectScalars(use.yiddish, String(String.UnicodeScalarView(word)), "\(what): the name it precedes",
                              sourceLocation: sourceLocation)
            } else {
                expectScalars(use.yiddish, entry.gikhText, "\(what): yiddish", sourceLocation: sourceLocation)
            }
            #expect(!use.task.isEmpty, "\(what): a task", sourceLocation: sourceLocation)
        }
    }

    @Test func theFixtureGivesTheExpectedModeC() throws {
        let file = try Self.transpile(try W09.text("report.gikh"))
        W09.expectCodeLines(file, try W09.text("report.expected"))
    }

    @Test func theFixturesReportHasOneRowPerFallbackTokenWithItsClassAndTask() throws {
        let file = try Self.transpile(try W09.text("report.gikh"))
        let report = FallbackReport.render([(path: W09.gikhPath, fallbacks: file.fallbacks)])
        expectScalars(report, try W09.text("report.expected.tsv"), "the report")
        #expect(Array(report.utf8) == Array(try W09.text("report.expected.tsv").utf8))
        #expect(
            file.fallbacks.map(\.fallbackClass) == [
                "macro", "requirement", "requirement", "override", "attribute", "enum-case-pattern",
                "builtin-label", "macro", "macro-argument", "tuple-label",
            ])
    }

    @Test(arguments: ["report", "requirements", "where", "builtin-label", "attribute", "tuple-label"])
    func everyUseMatchesItsSourceMapEntry(_ name: String) throws {
        let modeB = try W09.text("\(name).gikh")
        let manifest = name == "requirements" ? try W09.refinementManifest() : try W09.manifest()
        let file = try Self.transpile(modeB, dictionaries: try W09.dictionaries(manifest: manifest))
        #expect(!file.fallbacks.isEmpty)
        Self.expectUsesMatchTheMap(file, modeB)
    }

    @Test func aRequirementFromTheFallbackTableTakesTheEntrysTask() throws {
        let table = try FallbackTable(entries: [
            FallbackEntry(
                kind: .requirement, protocolName: "\u{05F4}מאדיפיקאטאר", englishProtocol: "Kit.Modifier",
                member: "גוף", englishMember: "body", task: "0049", location: nil)
        ])
        let dictionaries = ModeCDictionaries(keywords: try W09.keywords(), fallbacks: table)
        let file = try Self.transpile(
            """
            סטרוקטור ״קארטל: ״מאדיפיקאטאר {
                פונקציע גוף(_ א: Int) -> Int { א }
            }

            """, dictionaries: dictionaries)
        #expect(
            file.fallbacks == [
                FallbackUse(line: 2, column: 13, fallbackClass: "requirement", task: "0049", english: "body", yiddish: "גוף")
            ])
    }

    @Test func spelledOutImplicitNamesAreNoFallbacks() throws {
        let file = try Self.transpile(try W09.text("implicit.gikh"))
        #expect(!W09.insertedRows(file).isEmpty, "the fixture has inserted bindings")
        #expect(file.fallbacks == [])
    }

    @Test func rowsAreSortedByFilePathBytesThenLineThenColumn() {
        func use(_ line: Int, _ column: Int, _ english: String) -> FallbackUse {
            FallbackUse(line: line, column: column, fallbackClass: "attribute", task: "9101", english: english, yiddish: "א")
        }
        let report = FallbackReport.render([
            (path: "b.gikh", fallbacks: [use(3, 1, "e"), use(1, 9, "d"), use(1, 2, "c")]),
            (path: "\u{05D0}.gikh", fallbacks: [use(1, 1, "f")]),
            (path: "B.gikh", fallbacks: [use(2, 1, "a")]),
            (path: "a/z.gikh", fallbacks: [use(1, 1, "b")]),
        ])
        let row = { (path: String, line: Int, column: Int, english: String) in
            "\(path)\t\(line)\t\(column)\tattribute\t9101\t\(english)\t\u{05D0}\n"
        }
        expectScalars(
            report,
            row("B.gikh", 2, 1, "a") + row("a/z.gikh", 1, 1, "b") + row("b.gikh", 1, 2, "c") + row("b.gikh", 1, 9, "d")
                + row("b.gikh", 3, 1, "e") + row("\u{05D0}.gikh", 1, 1, "f"),
            "sorted rows")
    }

    @Test func fieldsAreEscapedAsInTheSourceMap() {
        let report = FallbackReport.render([
            (path: "a\tb\\c.gikh", fallbacks: [
                FallbackUse(line: 1, column: 2, fallbackClass: "macro", task: "0098", english: "x\ny", yiddish: "\u{05D0}\r")
            ])
        ])
        expectScalars(report, "a\\tb\\\\c.gikh\t1\t2\tmacro\t0098\tx\\ny\t\u{05D0}\\r\n", "escaped fields")
    }

    @Test func noFallbacksGiveAnEmptyReport() throws {
        #expect(FallbackReport.render([]) == "")
        let file = try Self.transpile("לאז א = 1\n")
        #expect(file.fallbacks == [])
        #expect(FallbackReport.render([(path: "a.gikh", fallbacks: file.fallbacks)]) == "")
    }

    @Test func aModeCFileMadeWithoutUsesHasNone() {
        let file = ModeCFile(text: "", sourceMap: SourceMap(gikhPath: "a.gikh", entries: []))
        #expect(file.fallbacks == [])
    }
}
