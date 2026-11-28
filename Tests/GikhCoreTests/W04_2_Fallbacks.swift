// W04.2: the `body` fallback applies only in conformance context; the fallback table loads,
// merges and checks its task references.
// Plan: docs/w04-test-plan.md section 3 (3.1 the fixture `fallback`, 3.2 loading, 3.3 task
// references). Fixtures: Tests/Fixtures/W04/corpus/fallback.*, Tests/Fixtures/W04/fallbacks
// (`table.yaml` = F, `problems.yaml`, the stand-in `tasks/` directory). Yiddish is compared by
// scalars or through fingerprints (`fp`), never with `String ==`.

import Foundation
import Testing
import GikhCore

@Suite struct W04_2_Fallbacks {

    private static func loc(_ file: String, _ line: Int) -> Loc {
        Loc(file: file, line: line)
    }

    private static func map(_ dictionaries: ModeCDictionaries? = nil) throws -> SourceMap {
        try W04.transpile("fallback", dictionaries: dictionaries).sourceMap
    }

    // MARK: 3.1.1 Conforming types get the English name

    @Test func exactlyTheConformingMembersAreWrittenInEnglish() throws {
        let expected: [W04.Row] = [
            (5, 9, 4, 13, .fallback, "body", "גוף"),
            (12, 9, 11, 13, .fallback, "body", "גוף"),
            (13, 10, 12, 15, .fallback, "run", "לויפן"),
            (17, 10, 16, 15, .fallback, "run", "לויפן"),
            (22, 9, 21, 13, .fallback, "body", "גוף"),
            (24, 9, 23, 13, .fallback, "body", "גוף"),
            (30, 9, 29, 13, .fallback, "body", "גוף"),
        ]
        let actual = try Self.map().entries.filter { $0.kind == .fallback }
        #expect(actual.map { fp($0) } == expected.map { fp(W04.entry($0)) })
    }

    // MARK: 3.1.2 The same Yiddish word elsewhere is unaffected

    @Test func theSameWordElsewhereStaysAName() throws {
        let expected: [(Int, Int, Int, Int, String)] = [
            (7, 13, 6, 17, "גוף"),
            (34, 9, 33, 13, "גוף"),
            (35, 10, 34, 15, "לויפן"),
            (38, 15, 37, 16, "גוף"),
            (39, 9, 38, 11, "לויפן"),
            (39, 22, 38, 19, "גוף"),
            (40, 12, 39, 13, "לויפן"),
            (42, 5, 41, 7, "גוף"),
            (42, 23, 41, 18, "גוף"),
            (43, 31, 42, 23, "גוף"),
        ]
        let words = ["גוף", "לויפן"]
        let actual = try Self.map().entries.filter { entry in
            entry.kind == .name && words.contains { W04.same(entry.gikhText, $0) }
        }
        #expect(actual.map { fp($0) } == expected.map { fp(W04.entry(($0.0, $0.1, $0.2, $0.3, .name, $0.4, $0.4))) })
        for entry in actual {
            expectScalars(entry.swiftText, entry.gikhText, "swiftText of \(fp(entry))")
        }
    }

    // MARK: 3.1.3 The fallback comes from the table, not from the word

    @Test func withoutTableEntriesNothingIsRenamed() throws {
        let d = ModeCDictionaries(keywords: try W04.table(), fallbacks: try FallbackTable(entries: []))
        let file = try W04.transpile("fallback", dictionaries: d)
        #expect(!file.sourceMap.entries.contains { $0.kind == .fallback })
        #expect(!W04.containsScalars(file.text, "body"), "the text contains body")
        #expect(!W04.containsScalars(file.text, "run"), "the text contains run")
    }

    // MARK: 3.1.4 Exact scalars

    @Test func aPointedMemberDoesNotMatchTheUnpointedWord() throws {
        let table = try FallbackTable(entries: [
            W04.fallback("״בליק", "Probe.View", "\u{05D2}\u{05BC}\u{05D5}\u{05E3}", "body", "9001", nil)
        ])
        let d = ModeCDictionaries(keywords: try W04.table(), fallbacks: table)
        let entries = try Self.map(d).entries
        #expect(!entries.contains { $0.kind == .fallback && W04.same($0.swiftText, "body") })
    }

    // MARK: 3.2.1 / 3.2.2 / 3.2.3 Loading the table

    static func fEntries() -> [FallbackEntry] {
        [
            W04.fallback("״בליק", "Probe.View", "גוף", "body", "9001", loc("table.yaml", 3)),
            W04.fallback("״סצענע", "Probe.Scene", "גוף", "body", "9002", loc("table.yaml", 4)),
            W04.fallback("״לויפער", "Probe.Runner", "לויפן", "run", "9003", loc("table.yaml", 5)),
        ]
    }

    @Test func theFixtureTableLoadsToItsThreeEntries() throws {
        let f = try W04.fallbackTable()
        #expect(f.entries.map { fp($0) } == Self.fEntries().map { fp($0) })
        #expect(f.entries.allSatisfy { $0.kind == .requirement })
    }

    @Test func emptyTablesAndTheProjectFileName() throws {
        let empty = try FallbackTable.load(SourceText(text: "format: 1\nfallbacks: []\n", file: "f.yaml"))
        #expect(empty.entries.isEmpty)
        #expect(FallbackTable.builtIn.entries.isEmpty)
        #expect(FallbackTable.projectFileName == "gikh-fallbacks.yaml")
    }

    @Test func anUnquotedTaskIsReadAsWritten() throws {
        let text = "format: 1\nfallbacks:\n"
            + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: 0059}\n"
        let table = try FallbackTable.load(SourceText(text: text, file: "f.yaml"))
        #expect(table.entries.map { fp($0) } == [fp(W04.fallback("״ב", "P.Q", "ג", "g", "0059", Self.loc("f.yaml", 3)))])
    }

    // MARK: 3.2.4 Errors

    enum Expected: Sendable {
        case error(FallbackTableError)
        /// `.file(.yamlSyntax(file: "f.yaml", line: _, message: _))`: the case and file only.
        case yamlSyntax
    }

    struct ErrorCase: Sendable, CustomTestStringConvertible {
        let label: String
        let text: String
        let expected: Expected
        var testDescription: String { label }
    }

    private static let f3 = Loc(file: "f.yaml", line: 3)

    static let errorCases: [ErrorCase] = [
        ErrorCase(label: "unclosed flow list", text: "format: 1\nfallbacks: [\n", expected: .yamlSyntax),
        ErrorCase(
            label: "document is a list", text: "- 1\n",
            expected: .error(.file(.notAMapping(Loc(file: "f.yaml", line: 1))))),
        ErrorCase(
            label: "unknown top-level key", text: "format: 1\nfallbacks: []\nextra: 1\n",
            expected: .error(.file(.unknownKey(f3, key: "extra")))),
        ErrorCase(
            label: "no format", text: "fallbacks: []\n",
            expected: .error(.file(.unsupportedFormat(file: "f.yaml", found: nil)))),
        ErrorCase(
            label: "format 2", text: "format: 2\nfallbacks: []\n",
            expected: .error(.file(.unsupportedFormat(file: "f.yaml", found: "2")))),
        ErrorCase(
            label: "no fallbacks", text: "format: 1\n",
            expected: .error(.file(.missingKey(Loc(file: "f.yaml", line: 1), key: "fallbacks")))),
        ErrorCase(
            label: "fallbacks is a mapping", text: "format: 1\nfallbacks: {}\n",
            expected: .error(
                .file(.wrongType(Loc(file: "f.yaml", line: 2), key: "fallbacks", expected: .list)))),
        ErrorCase(
            label: "an item is not a mapping", text: "format: 1\nfallbacks:\n  - 5\n",
            expected: .error(.file(.notAMapping(f3)))),
        ErrorCase(
            label: "unknown entry key note",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"0001\", note: x}\n",
            expected: .error(.file(.unknownKey(f3, key: "note")))),
        ErrorCase(
            label: "no task",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g}\n",
            expected: .error(.file(.missingKey(f3, key: "task")))),
        ErrorCase(
            label: "no kind and no task",
            text: "format: 1\nfallbacks:\n"
                + "  - {protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g}\n",
            expected: .error(.file(.missingKey(f3, key: "kind")))),
        ErrorCase(
            label: "task is a list",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: [1]}\n",
            expected: .error(.file(.wrongType(f3, key: "task", expected: .string)))),
        ErrorCase(
            label: "kind macro",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: macro, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "kind"))),
        ErrorCase(
            label: "kind macro and task 1",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: macro, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"1\"}\n",
            expected: .error(.invalidValue(f3, key: "kind"))),
        ErrorCase(
            label: "protocol with a space",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: \"״ב ליק\", english-protocol: P.Q, member: ג, english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "protocol"))),
        ErrorCase(
            label: "empty protocol",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: \"\", english-protocol: P.Q, member: ג, english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "protocol"))),
        ErrorCase(
            label: "member with a dot",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: גו.ף, english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "member"))),
        ErrorCase(
            label: "member with a ZWJ",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: \"ג\\U0000200Dף\", english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "member"))),
        ErrorCase(
            label: "english-protocol with an empty component",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: \"P..Q\", member: ג, english-member: g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "english-protocol"))),
        ErrorCase(
            label: "english-member starting with a digit",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: 1g, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "english-member"))),
        ErrorCase(
            label: "english-member in Hebrew letters",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: גג, task: \"0001\"}\n",
            expected: .error(.invalidValue(f3, key: "english-member"))),
        ErrorCase(
            label: "task of two digits",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"49\"}\n",
            expected: .error(.invalidValue(f3, key: "task"))),
        ErrorCase(
            label: "task with a letter",
            text: "format: 1\nfallbacks:\n"
                + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"00a9\"}\n",
            expected: .error(.invalidValue(f3, key: "task"))),
    ]

    @Test(arguments: errorCases)
    func loadingThrowsTheFirstProblem(_ c: ErrorCase) {
        let error = thrownFallbackError {
            try FallbackTable.load(SourceText(text: c.text, file: "f.yaml"))
        }
        guard let error else {
            Issue.record("\(c.label): nothing was thrown")
            return
        }
        switch c.expected {
        case .yamlSyntax:
            if case .file(.yamlSyntax(let file, _, _)) = error {
                #expect(file == "f.yaml", "\(c.label)")
            } else {
                Issue.record("\(c.label): expected file(yamlSyntax(f.yaml, ...)), got \(fp(error))")
            }
        case .error(let expected):
            #expect(fp(error) == fp(expected), "\(c.label)")
        }
    }

    @Test func aRepeatedKindProtocolAndMemberIsADuplicate() {
        let text = "format: 1\nfallbacks:\n"
            + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"0001\"}\n"
            + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: h, task: \"0001\"}\n"
        expectFallbackError(
            .duplicate(
                first: W04.fallback("״ב", "P.Q", "ג", "g", "0001", Self.loc("f.yaml", 3)),
                second: W04.fallback("״ב", "P.Q", "ג", "h", "0001", Self.loc("f.yaml", 4)))
        ) {
            try FallbackTable.load(SourceText(text: text, file: "f.yaml"))
        }
    }

    // MARK: 3.2.5 Merging

    @Test func mergingAppendsAndRefusesDuplicates() throws {
        let f = try W04.fallbackTable()
        let withEmpty = try f.merged(with: try FallbackTable(entries: []))
        #expect(withEmpty.entries.map { fp($0) } == Self.fEntries().map { fp($0) })

        let eText = "format: 1\nfallbacks:\n"
            + "  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g, task: \"0001\"}\n"
        let e = try FallbackTable.load(SourceText(text: eText, file: "f.yaml"))
        let merged = try f.merged(with: e)
        #expect(
            merged.entries.map { fp($0) }
                == (Self.fEntries() + [W04.fallback("״ב", "P.Q", "ג", "g", "0001", Self.loc("f.yaml", 3))]).map { fp($0) })

        let first = Self.fEntries()[0]
        expectFallbackError(.duplicate(first: first, second: first)) {
            try f.merged(with: f)
        }
    }

    // MARK: 3.2.6 No silent deduplication, exact scalars

    @Test func equalEntriesAreADuplicateButCanonicallyEquivalentOnesAreNot() throws {
        let e = W04.fallback("״ב", "P.Q", "ג", "g", "0001", nil)
        expectFallbackError(.duplicate(first: e, second: e)) {
            try FallbackTable(entries: [e, e])
        }
        let decomposed = W04.fallback("״ב", "P.Q", "\u{05D0}\u{05B7}", "g", "0001", nil)
        let presentation = W04.fallback("״ב", "P.Q", "\u{FB2E}", "g", "0001", nil)
        let table = try FallbackTable(entries: [decomposed, presentation])
        #expect(table.entries.map { fp($0) } == [fp(decomposed), fp(presentation)])
    }

    // MARK: 3.3 Task references

    private static var tasks: URL { W04.fixtureURL("fallbacks/tasks") }

    @Test func theFixtureTableReferencesFallbackTasksOnly() throws {
        let problems = try W04.fallbackTable().taskProblems(tasksDirectory: Self.tasks)
        #expect(problems.map { fp($0) } == [], "\(problems.map { fp($0) })")
    }

    @Test func everyKindOfTaskProblemIsReportedInOrder() throws {
        let table = try FallbackTable.load(
            SourceText(text: try W04.fixture("fallbacks/problems.yaml"), file: "problems.yaml"))
        func entry(_ member: String, _ english: String, _ task: String, _ line: Int) -> FallbackEntry {
            W04.fallback("״א", "Probe.A", member, english, task, Self.loc("problems.yaml", line))
        }
        let expected: [FallbackTaskProblem] = [
            .noTaskFile(entry("ג", "c", "9004", 4)),
            .notAFallbackTask(entry("ד", "d", "9005", 5), fileName: "9005-not-a-fallback.md", kind: "bug"),
            .severalTaskFiles(entry("ה", "e", "9006", 6), fileNames: ["9006-a.md", "9006-b.md"]),
            .notAFallbackTask(entry("ו", "f", "9007", 7), fileName: "9007-no-kind.md", kind: nil),
            .notAFallbackTask(entry("ז", "g", "9008", 8), fileName: "9008-kind-outside.md", kind: nil),
        ]
        let problems = table.taskProblems(tasksDirectory: Self.tasks)
        #expect(problems.map { fp($0) } == expected.map { fp($0) })
    }
}
