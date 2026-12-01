// Task 0130, finding F2, `gikh audit` (TL §4): one regression pin. The audit takes its project
// symbols from declaration occurrences in the Mode C files (`AuditReport.build`), and its store
// is the app's own build, which holds every file's unit; with such a store an own extension
// member of a framework type is not listed at the head, and must stay so. Passes at the head.
// (The audit of a store with missing units is not pinned: see the report §6.)
//
// The fixture's complete store stands in for a Mode C build: each file is taken as the Mode C
// of `src/<name>.gikh` (Mode C line L is .gikh line L − 1).

import Foundation
import Testing
import GikhCore

@Suite struct T0130_4_OwnExtensionAudit {

    static let modeCFiles = [
        T0130.extensionsFile: "src/Extensions.gikh", T0130.sameFile: "src/SameFile.gikh", T0130.useFile: "src/Use.gikh",
    ]

    @Test func theAuditListsNoOwnExtensionMemberAndKeepsTheFrameworkMembersBesideThem() throws {
        let report = AuditReport.build(
            label: "OwnExt", occurrences: try T0130.completeStore(), modeCFiles: Self.modeCFiles,
            table: try T0130.table(), config: try W08.config("scan"), manifest: try W08.manifest("audit"),
            macros: try W08.macros("audit"))
        for member in T0130OwnMember.inUseFile + T0130OwnMember.inSameFile {
            let use = SymbolUse(file: Self.modeCFiles[member.file]!, line: member.line - 1)
            for entry in report.entries where entry.symbol.english.text == member.signature {
                #expect(!entry.symbol.uses.contains(use), "own \(member.what) listed: \(T0130.rowWithUses(entry.symbol))")
            }
        }
        let own: Set<String> = [
            "average(of:)", "middle", "blank", "pair(_:_:)", "subscript(wrapping:)", "init(twice:)", "total()", "spread",
            "second()", "isLong", "tally(of:)", "keyCount()", "isSingle", "none", "subscript(orZero:)", "init(single:_:)",
        ]
        #expect(report.entries.allSatisfy { !own.contains($0.symbol.english.text) })
        let rows = Set(report.entries.map { "\($0.symbol.namespace.path) \($0.symbol.english.text) \($0.firstUse)" })
        for row in [
            "Swift.Array init(repeating:count:) src/Use.gikh:21", "Swift.String hasPrefix(_:) src/Use.gikh:18",
            "Swift.Sequence sorted() src/Use.gikh:20", "Swift.Dictionary values src/SameFile.gikh:11",
        ] {
            #expect(rows.contains(row), "missing «\(row)» in \(rows.sorted())")
        }
    }
}
