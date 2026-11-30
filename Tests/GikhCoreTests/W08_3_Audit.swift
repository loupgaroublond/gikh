// W08.3: `gikh audit --compiled` lists the framework symbols a Mode C build uses in English and
// whether ביבליאטעק covers them (TL §4). Plan: docs/w08-test-plan.md section 4.1.
// Fixtures: Tests/Fixtures/W08/audit (a hand-made client of a one-file wrapper module).

import Foundation
import Testing
import GikhCore

@Suite struct W08_3_Audit {

    static let modeCFiles = ["modec/main.swift": "Sources/main.gikh"]

    static func build(
        manifest: BibliotekManifest? = nil, modeCFiles: [String: String] = Self.modeCFiles
    ) throws -> AuditReport {
        AuditReport.build(
            label: "fixture", occurrences: try IndexDump.parse(try W08.text("audit/index-dump.tsv")),
            modeCFiles: modeCFiles, table: try W08.graphTable("audit"), config: try W08.config("audit"),
            manifest: try manifest ?? W08.manifest("audit"), macros: try W08.macros("audit"))
    }

    @Test func theReportIsTheGoldenByteForByte() throws {
        let report = try Self.build()
        expectTextBytes(report.text, try W08.text("audit/expected.txt"), "audit")
        #expect(report.hasUncovered)
    }

    @Test func theThreeEntriesHaveTheExpectedStatuses() throws {
        let report = try Self.build()
        #expect(report.entries.count == 3)
        #expect(report.entries.map(\.status) == [.uncovered, .fallback, .fallback])
        #expect(report.entries.map(\.firstUse) == ["Sources/main.gikh:2", "Sources/main.gikh:3", "Sources/main.gikh:3"])
        #expect(report.entries.map { $0.symbol.english.text } == [
            "init(fileURLWithPath:)", "lastPathComponent", "print(_:separator:terminator:)",
        ])
    }

    @Test func theWrappersOwnSymbolsAndTheProjectsVariableDoNotAppear() throws {
        let report = try Self.build()
        for entry in report.entries {
            let name = entry.symbol.english.text
            #expect(name != "path" && name != "String" && name != "אדרעס" && name != "וועג" && name != "init(_:)")
        }
        #expect(!report.text.contains("וועג"))
    }

    @Test func withoutTheUnwrappedEntryTheRowBecomesUncovered() throws {
        var manifest = try W08.manifest("audit")
        let before = manifest.unwrapped.count
        manifest.unwrapped.removeAll { $0.english.text == "lastPathComponent" }
        try #require(manifest.unwrapped.count == before - 1)
        let report = try Self.build(manifest: manifest)

        var expected = try W08.text("audit/expected.txt")
        let fallbackRow =
            "fallback   Foundation.URL  lastPathComponent               var   1  Sources/main.gikh:3  missing-words; fallback: untranslated (task 0903)"
        let uncoveredRow =
            "uncovered  Foundation.URL  lastPathComponent               var   1  Sources/main.gikh:3  not-selected"
        try #require(expected.contains(fallbackRow))
        expected = expected.replacingOccurrences(of: fallbackRow, with: uncoveredRow)
        expected = expected.replacingOccurrences(of: "2 fallback, 0 wrapped, 1 uncovered", with: "1 fallback, 0 wrapped, 2 uncovered")
        expectTextBytes(report.text, expected, "audit without the unwrapped entry")
        #expect(report.hasUncovered)
    }

    @Test func withNoModeCFilesTheReportIsTheFirstLineOnly() throws {
        let report = try Self.build(modeCFiles: [:])
        #expect(report.entries.isEmpty)
        #expect(!report.hasUncovered)
        expectTextBytes(
            report.text, "gikh audit: fixture: 0 symbols used in English in Mode C: 0 fallback, 0 wrapped, 0 uncovered\n",
            "empty audit")
    }

    /// W07 added the unwrapped reason `keyword-word` (D-0045, fallback class `untranslated`): a
    /// symbol whose Yiddish name would read as a keyword stays English in Mode C and is tracked by
    /// the class's task, so the audit lists it as a fallback, never as uncovered.
    @Test func aKeywordWordUnwrappedSymbolIsAFallbackWithTheTaskOfItsClass() throws {
        var manifest = try W08.manifest("audit")
        let index = try #require(manifest.unwrapped.firstIndex { $0.english.text == "lastPathComponent" })
        manifest.unwrapped[index].reason = .keywordWord
        manifest.unwrapped[index].fallback = .untranslated
        manifest.unwrapped[index].words = []
        let report = try Self.build(manifest: manifest)

        let golden = try W08.text("audit/expected.txt")
        let before = "missing-words; fallback: untranslated (task 0903)"
        try #require(golden.contains(before))
        let expected = golden.replacingOccurrences(of: before, with: "keyword-word; fallback: untranslated (task 0903)")
        expectTextBytes(report.text, expected, "audit with a keyword-word symbol")
        #expect(report.entries.map(\.status) == [.uncovered, .fallback, .fallback])
    }

    /// The step 2 of W08.3.sh at the level of the pure function: with a manifest entry for the
    /// initializer the row is `wrapped` (an A to B gap, not a ביבליאטעק gap) and nothing is uncovered.
    @Test func aManifestEntryMakesTheRowWrappedAndNothingIsUncovered() throws {
        let manifest = try BibliotekManifest.load(try W08.source("audit/manifest-with-init.yaml"))
        let report = try Self.build(manifest: manifest)
        expectTextBytes(report.text, try W08.text("audit/expected-with-init.txt"), "audit with the init entry")
        #expect(!report.hasUncovered)
        #expect(report.entries.map(\.status) == [.wrapped, .fallback, .fallback])
    }
}
