// Task 0130, finding F2: the three formats of `gikh scan` (TL §3.6) for the fixture
// (T0130Support.swift), byte for byte: 35 framework symbols and no own extension member, so no
// line of any format names one and the diff has no `+` line for one (check W09.0 fails on any
// line that starts with `+ `). Regression pins; all pass at the head.
//
// Goldens: Tests/Fixtures/T0130/. Dictionaries: the W08 scan fixture's.

import Foundation
import Testing
import GikhCore

@Suite struct T0130_2_OwnExtensionFormats {

    static let ownNames = [
        "average(of:)", "tally(of:)", "init(twice:)", "pair(_:_:)", "isLong", "second()", "keyCount()", "(orZero:)",
        "(wrapping:)", "init(single:_:)", "middle", "blank", "spread", "isSingle", "total()",
    ]

    @Test func theTableIsTheGoldenAndNamesNoOwnMember() throws {
        let table = try T0130.report(try T0130.completeStore()).tableText
        expectTextBytes(table, try T0130.text("expected.table.txt"), "table")
        #expect(table.hasPrefix("gikh scan: OwnExt: 35 symbols, "), "\(table.prefix(80))")
        for name in Self.ownNames { #expect(!table.contains(name), "\(name) in the table") }
    }

    @Test func theYAMLIsTheGoldenAndNamesNoOwnMember() throws {
        let yaml = try T0130.report(try T0130.completeStore()).yamlText
        expectTextBytes(yaml, try T0130.text("expected.yaml"), "yaml")
        for name in Self.ownNames { #expect(!yaml.contains(name), "\(name) in the yaml") }
    }

    /// Against an empty selection every selectable symbol is a `+` line: the 35 framework ones.
    @Test func theDiffAgainstAnEmptySelectionIsTheGoldenAndNamesNoOwnMember() throws {
        let diff = try T0130.report(try T0130.completeStore()).diffText(selection: [], selectionLabel: "selection.yaml")
        expectTextBytes(diff, try T0130.text("expected-empty-selection.diff"), "diff")
        #expect(diff.split(separator: "\n").filter { $0.hasPrefix("+ ") }.count == 35)
        for name in Self.ownNames { #expect(!diff.contains(name), "\(name) in the diff") }
    }

    /// Against a selection that holds the framework symbols no `+` line is left (W09.0).
    @Test func theDiffAgainstASelectionOfTheFrameworkSymbolsHasNoPlusLine() throws {
        let report = try T0130.report(try T0130.completeStore())
        let selection = try BibliotekSelection.load(SourceText(text: try T0130.text("expected.yaml"), file: "selection.yaml"))
        #expect(selection.count == 35)
        expectTextBytes(
            report.diffText(selection: selection, selectionLabel: "selection.yaml"),
            "--- selection.yaml\n+++ gikh scan: OwnExt\n", "diff")
    }
}
