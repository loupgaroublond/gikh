// W08.1: the three formats of `gikh scan` (TL §3.6) byte for byte, and the merge of reports.
// Plan: docs/w08-test-plan.md section 2.1. Fixtures: Tests/Fixtures/W08/scan.

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_Formats {

    @Test func theTableIsTheGolden() throws {
        let report = try W08.noteToolReport()
        expectTextBytes(report.tableText, try W08.text("scan/expected.table.txt"), "table")
    }

    @Test func theYAMLIsTheGolden() throws {
        let report = try W08.noteToolReport()
        expectTextBytes(report.yamlText, try W08.text("scan/expected.yaml"), "yaml")
    }

    @Test func theDiffAgainstTheSelectionIsTheGolden() throws {
        let report = try W08.noteToolReport()
        let selection = try BibliotekSelection.load(try W08.source("scan/selection.yaml"))
        #expect(selection.count == 15)
        expectTextBytes(
            report.diffText(selection: selection, selectionLabel: "selection.yaml"),
            try W08.text("scan/expected.diff"), "diff")
    }

    @Test func theYAMLLoadsAsASelectionWithTwentyTwoSymbols() throws {
        let report = try W08.noteToolReport()
        let loaded = try BibliotekSelection.load(SourceText(text: report.yamlText, file: "scan.yaml"))
        #expect(loaded.count == 22)
    }

    @Test func theDiffAgainstTheScansOwnYAMLIsOnlyItsTwoHeaderLines() throws {
        let report = try W08.noteToolReport()
        let own = try BibliotekSelection.load(SourceText(text: report.yamlText, file: "scan.yaml"))
        let diff = report.diffText(selection: own, selectionLabel: "selection.yaml")
        expectTextBytes(diff, "--- selection.yaml\n+++ gikh scan: NoteTool\n", "diff against itself")
    }

    @Test func theReportHasTheLabelPrecisionAndTwentyTwoEntries() throws {
        let report = try W08.noteToolReport()
        expectScalars(report.label, "NoteTool")
        #expect(report.precision == .index)
        #expect(report.entries.count == 22)
        #expect(report.entries.filter { $0.status == .covered }.count == 11)
        #expect(report.entries.filter { $0.status == .untranslated }.count == 11)
    }

    @Test func theNoteOfAnEntryIsItsTableNote() throws {
        let report = try W08.noteToolReport()
        let description = try #require(
            report.entries.first { $0.symbol.english.text == "description" })
        expectScalars(description.note, "wrapped; fallback: requirement; implements: requirement")
        let encode = try #require(report.entries.first { $0.symbol.english.text == "encode(_:)" })
        expectScalars(encode.note, "missing-words; fallback: untranslated; words: encode")
        let json = try #require(report.entries.first { $0.symbol.english.text == "JSONEncoder" })
        expectScalars(json.note, "not-selected; words: JSON, encoder")
    }

    @Test func theGroupLabelIsTheGroupsEnglishName() throws {
        let report = try W08.noteToolReport()
        for entry in report.entries {
            let label = ScanReport.groupLabel(of: entry.symbol)
            #expect(label == "Swift" || label == "Foundation", "\(label)")
        }
    }

    /// W07 added the unwrapped reason `keyword-word` (D-0045): untranslated, fallback class
    /// `untranslated`, and the symbol stays selectable (it is the lexicon that must change).
    @Test func aKeywordWordUnwrappedSymbolIsUntranslatedWithItsFallbackClass() throws {
        var dictionaries = try W08.scanDictionaries()
        let index = try #require(
            dictionaries.manifest.unwrapped.firstIndex { $0.english.text == "init(fileURLWithPath:)" })
        dictionaries.manifest.unwrapped[index].reason = .keywordWord
        dictionaries.manifest.unwrapped[index].fallback = .untranslated
        dictionaries.manifest.unwrapped[index].words = []
        let report = ScanReport.build(
            label: "NoteTool", resolution: SymbolResolution(precision: .index, symbols: try W08.noteToolSymbols()),
            dictionaries: dictionaries)
        let entry = try #require(report.entries.first { $0.symbol.english.text == "init(fileURLWithPath:)" })
        #expect(entry.status == .untranslated)
        #expect(entry.fallback == [.untranslated])
        #expect(entry.selectable)
        expectScalars(entry.note, "keyword-word; fallback: untranslated")
        expectTextBytes(
            report.tableText,
            try W08.text("scan/expected.table.txt").replacingOccurrences(
                of: "missing-words; fallback: untranslated; words: file, with",
                with: "keyword-word; fallback: untranslated"),
            "table with a keyword-word symbol")
    }

    // MARK: A report with no symbols

    @Test func aReportWithNoSymbolsIsTheFirstLineOnly() {
        let report = ScanReport(label: "Empty", precision: .index, entries: [])
        expectTextBytes(
            report.tableText,
            "gikh scan: Empty: 0 symbols, 0 covered, 0 untranslated (resolution: index)\n", "empty table")
        expectTextBytes(
            report.yamlText,
            "# GENERATED by `gikh scan`: Empty (resolution: index). Loads as bibliotek/selection.yaml.\nformat: 1\nsymbols: []\n",
            "empty yaml")
    }

    @Test func anEmptyReportsYAMLLoadsAsAnEmptySelection() throws {
        let report = ScanReport(label: "Empty", precision: .index, entries: [])
        let loaded = try BibliotekSelection.load(SourceText(text: report.yamlText, file: "scan.yaml"))
        #expect(loaded.isEmpty)
    }
}

@Suite struct W08_1_Merge {

    @Test func mergingTheReportWithItselfDoublesTheUses() throws {
        let report = try W08.noteToolReport()
        let merged = ScanReport.merge([report, report])
        expectScalars(merged.label, "NoteTool, NoteTool")
        #expect(merged.precision == .index)
        #expect(merged.entries.count == 22)
        for (one, two) in zip(report.entries, merged.entries) {
            #expect(one.symbol.namespace == two.symbol.namespace)
            #expect(one.symbol.english == two.symbol.english)
            #expect(one.symbol.kind == two.symbol.kind)
            #expect(two.symbol.uses.count == 2 * one.symbol.uses.count)
            #expect(one.status == two.status)
        }
    }

    @Test func mergingOneReportKeepsIt() throws {
        let report = try W08.noteToolReport()
        let merged = ScanReport.merge([report])
        expectTextBytes(merged.tableText, report.tableText, "merge of one")
    }
}
