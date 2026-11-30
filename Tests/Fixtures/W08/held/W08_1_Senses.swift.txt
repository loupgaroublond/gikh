// HELD (not compiled): W08.1, `gikh scan --format yaml` carries the `senses` keys of the selection
// over (D-0044 item 1; evidence/W07/implementation-report.md section 10).
//
// Activation: when the implementation gives ScanReport the declaration assumed below, copy this
// file to Tests/GikhCoreTests/W08_1_Senses.swift (it is then a normal W08_1_ suite) and the three
// fixtures in this directory to Tests/Fixtures/W08/scan/ (selection-senses.yaml,
// expected-senses.yaml, expected-senses.diff). They were made from scan/selection.yaml,
// scan/expected.yaml and scan/expected.diff by changing exactly: the Date item (senses: {date:
// moment}), the lastPathComponent item (senses: {path: location}; the scan does not use it, so it
// is dropped), and the `---` line of the diff.
//
// ASSUMED DECLARATIONS (the skeleton has neither; `yamlText` and `diffText(selection:...)` have
// no way to see the selection's senses):
//
//   extension ScanReport {
//       /// `--format yaml` with the `senses` of every `selection` item that is also an item line
//       /// of this report carried over, written as a flow mapping `senses: {<key>: <tag>, ...}`
//       /// sorted by key (Unicode scalars) after `english: "<signature>"`. With an empty
//       /// selection it equals `yamlText`.
//       public func yamlText(selection: [SelectedSymbol]) -> String
//   }
//
// and `diffText(selection:selectionLabel:)` compares namespace and signature only (a senses
// difference is never a diff line; a removed item is printed without its senses).

import Foundation
import Testing
import GikhCore

@Suite struct W08_1_Senses {

    @Test func theSelectionsSensesAreCarriedOverAndOnlyForSymbolsTheScanLists() throws {
        let report = try W08.noteToolReport()
        let selection = try BibliotekSelection.load(try W08.source("scan/selection-senses.yaml"))
        #expect(selection.filter { !$0.senses.isEmpty }.count == 2)
        expectTextBytes(report.yamlText(selection: selection), try W08.text("scan/expected-senses.yaml"), "yaml")
    }

    @Test func theCarriedOverYAMLLoadsAsASelectionWithTheSameSenses() throws {
        let report = try W08.noteToolReport()
        let selection = try BibliotekSelection.load(try W08.source("scan/selection-senses.yaml"))
        let loaded = try BibliotekSelection.load(
            SourceText(text: report.yamlText(selection: selection), file: "scan.yaml"))
        #expect(loaded.count == 22)
        let date = try #require(loaded.first { $0.english.text == "Date" })
        #expect(date.senses == ["date": "moment"])
        #expect(loaded.filter { !$0.senses.isEmpty }.count == 1)
    }

    @Test func withNoSelectionItIsThePlainYAML() throws {
        let report = try W08.noteToolReport()
        expectTextBytes(report.yamlText(selection: []), report.yamlText, "no selection")
    }

    @Test func aDifferenceInSensesAloneIsNotADiffLine() throws {
        let report = try W08.noteToolReport()
        let selection = try BibliotekSelection.load(try W08.source("scan/selection-senses.yaml"))
        expectTextBytes(
            report.diffText(selection: selection, selectionLabel: "selection-senses.yaml"),
            try W08.text("scan/expected-senses.diff"), "diff")
    }
}
