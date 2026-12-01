// Task 0130, finding F2, the index path (`gikh scan --built`, TL §3.3): a member the scanned
// module itself declares in an extension of a framework type is the program's own, not a
// framework symbol, and is not reported; a framework member of the same type used beside it is.
//
// Regression pins: with a store that holds every file's unit the head gets this right, because
// each own member has a declaration occurrence in a project file (TL §3.3 "Project symbols").
// All pass at the head. (F2 arose from a store with one unit; see T0130_5.)
//
// Shadowing, decided by the compiler and so by the index: `word.hasPrefix(3)` is the own
// overload `String.hasPrefix(_: Int)` (not reported) and `word.hasPrefix("a")` is Swift's
// (reported, one use); `word.first` is the own `String.first`, which the compiler prefers to
// `Collection.first` because it is declared on the concrete type (not reported).

import Foundation
import Testing
import GikhCore

@Suite struct T0130_1_OwnExtensionIndex {

    @Test(arguments: T0130OwnMember.inUseFile + T0130OwnMember.inSameFile)
    func withTheCompleteStoreAnOwnExtensionMemberIsNotReported(_ member: T0130OwnMember) throws {
        member.expectNotReported(in: try T0130.resolve(try T0130.completeStore()))
    }

    @Test func withTheCompleteStoreNoOwnNameAppearsAtAllAndNothingIsUnresolved() throws {
        let symbols = try T0130.resolve(try T0130.completeStore())
        // Signatures no framework symbol of the fixture has.
        let own: Set<String> = [
            "average(of:)", "middle", "blank", "pair(_:_:)", "subscript(wrapping:)", "init(twice:)", "total()", "spread",
            "second()", "isLong", "tally(of:)", "keyCount()", "isSingle", "none", "subscript(orZero:)", "init(single:_:)",
            "Reading", "value", "useOtherFile(readings:values:word:)", "useSameFile(table:)",
        ]
        for symbol in symbols {
            #expect(!own.contains(symbol.english.text), "own name reported: \(T0130.rowWithUses(symbol))")
            #expect(!symbol.unresolved, "unresolved: \(T0130.rowWithUses(symbol))")
        }
        #expect(symbols.count == 35)
    }

    /// The framework members used beside the own ones, with exactly their uses.
    @Test func withTheCompleteStoreTheFrameworkMembersBesideThemAreReportedWithTheirUses() throws {
        let rows = Set(try T0130.resolve(try T0130.completeStore()).map(T0130.rowWithUses))
        let expected = [
            "Swift.Array init(repeating:count:) init @Sources/OwnExt/Use.swift:22",
            "Swift.BidirectionalCollection last var @Sources/OwnExt/Use.swift:20",
            "Swift.Double pi var @Sources/OwnExt/Use.swift:25",
            "Swift.Sequence contains(_:) func @Sources/OwnExt/Use.swift:23",
            "Swift.Sequence sorted() func @Sources/OwnExt/Use.swift:21",
            "Swift.Dictionary values var @Sources/OwnExt/SameFile.swift:12",
            "Swift.Dictionary merging(_:uniquingKeysWith:) func @Sources/OwnExt/SameFile.swift:13",
            // Inside the own extensions' bodies: framework members all the same.
            "Swift.Collection dropFirst(_:) func @Sources/OwnExt/Extensions.swift:22",
            "Swift.Sequence reduce(_:_:) func @Sources/OwnExt/Extensions.swift:17",
        ]
        for row in expected { #expect(rows.contains(row), "missing «\(row)» in \(rows.sorted())") }
    }

    /// `hasPrefix(_:)`: the own overload on line 17 is not a use, Swift's on line 19 is the only one.
    @Test func anOwnOverloadOfAFrameworkMethodLeavesOnlyTheFrameworkCall() throws {
        let found = try T0130.resolve(try T0130.completeStore()).filter { $0.english.text == "hasPrefix(_:)" }
        #expect(found.map(T0130.rowWithUses) == ["Swift.String hasPrefix(_:) func @Sources/OwnExt/Use.swift:19"])
    }

    /// `first`: `word.first` on line 18 is the own `String.first`; the only use of
    /// `Collection.first` is the one inside the own extension of Collection.
    @Test func anOwnPropertyNamedLikeAFrameworkPropertyIsNotAUseOfTheFrameworkOne() throws {
        let found = try T0130.resolve(try T0130.completeStore()).filter { $0.english.text == "first" }
        #expect(found.map(T0130.rowWithUses) == ["Swift.Collection first var @Sources/OwnExt/Extensions.swift:22"])
    }

    /// TL §3.3 "Project symbols": every own extension member's USR is one, and no framework USR.
    @Test func theOwnExtensionMembersAreProjectSymbolsAndTheFrameworkMembersAreNot() throws {
        let store = try T0130.completeStore()
        let project = IndexResolution.projectUSRs(in: store, isProjectFile: W08.isProjectFile)
        for usr in [
            "s:Sa6OwnExtE7average2ofSds7KeyPathCyxSdG_tF", "s:Sa6OwnExtE5twiceSayxGx_tcfc", "s:Sa6OwnExtSdRszlE5totalSdyF",
            "s:Sl6OwnExtE6isLongSbvp", "s:ST6OwnExtE5tally2ofSds7KeyPathCy7ElementQzSdG_tF", "s:SS6OwnExtE9hasPrefixySbSiF",
        ] {
            try #require(store.contains { $0.usr == usr })
            #expect(project.contains(usr), "\(usr)")
        }
        for usr in [
            "s:Sa", "s:Sa9repeating5countSayxGx_Sitcfc", "s:SS9hasPrefixySbSSF", "s:SKsE4last7ElementQzSgvp", "s:Sd2piSdvpZ",
        ] {
            try #require(store.contains { $0.usr == usr })
            #expect(!project.contains(usr), "\(usr)")
        }
    }
}
