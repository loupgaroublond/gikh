// Task 0130, finding F2, the syntactic path (`gikh scan` without a build, TL §3.4). The table of
// §3.4 leaves out "names declared anywhere in the project", and the head does so for a member
// reached through a value (`x.f(…)`, `x.p`). It does not for a member reached through a
// capitalized framework type name: `Array.pair(…)`, `Array<Double>.blank` and `Array(twice: …)`
// give `?.Array pair(_:_:) func`, `?.Array blank var` and `?.Array init(twice:) init` although the
// project declares all three in `extension Array`.
//
// Pinned:
// - `T.f(…)` and `T.p` (also `T<A>.…`) on a framework type name give no `?.T` member row when the
//   project declares a function, or a property, of that name (by name, as for `x.f(…)`: syntax
//   cannot tell which extension a name comes from, so an own member of an extension of a protocol
//   reached through a conforming type is covered too);
// - `T(<labels>)` and `T.init(<labels>)` give no `?.T init(<labels>)` row when the project
//   declares, in an extension of `T`, an initializer with exactly those labels;
// - a framework member or initializer used beside them is reported as today.
// Not pinned: the `? T type` row of the type name itself (it is a use of the type either way);
// an own initializer declared in an extension of a protocol; an own initializer called with other
// labels than declared (defaulted parameters); subscripts (the syntactic scan has no subscript
// rows).

import Foundation
import Testing
import GikhCore

@Suite struct T0130_3_OwnExtensionSyntactic {

    static func expect(
        _ text: String, lacks absent: [String], has present: [String] = [],
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let rows = try T0130.syntacticRows(text)
        for row in absent where rows.contains(row) {
            Issue.record("the program's own member is reported: «\(row)»; rows: \(rows.sorted())", sourceLocation: sourceLocation)
        }
        for row in present where !rows.contains(row) {
            Issue.record("missing «\(row)»; rows: \(rows.sorted())", sourceLocation: sourceLocation)
        }
    }

    // MARK: Fail at the head

    @Test func anOwnStaticMethodOfAFrameworkType() throws {
        try Self.expect(
            """
            extension Array {
                static func pair(_ one: Element, _ two: Element) -> [Element] { [one, two] }
            }
            func f() -> Int {
                let a = Array.pair(1, 2)
                let b = Array<Int>.pair(3, 4)
                return a.count + b.count
            }

            """, lacks: ["?.Array pair(_:_:) func"], has: ["? count var"])
    }

    @Test func anOwnStaticPropertyOfAFrameworkType() throws {
        try Self.expect(
            """
            extension Double {
                static var half: Double { 0.5 }
            }
            func f() -> Double { Double.half + Double.pi + Double(Array<Double>.blank.count) }
            extension Array {
                static var blank: [Element] { [] }
            }

            """, lacks: ["?.Double half var", "?.Array blank var"], has: ["?.Double pi var"])
    }

    @Test func anOwnInitializerOfAFrameworkType() throws {
        try Self.expect(
            """
            extension Array {
                init(twice element: Element) { self = [element, element] }
            }
            func f() -> Int {
                let a = Array(twice: 2.0)
                let b = Array<Int>(twice: 2)
                let c = Array.init(twice: "x")
                let d = Array(repeating: 1.0, count: 2)
                return a.count + b.count + c.count + d.count
            }

            """, lacks: ["?.Array init(twice:) init"], has: ["?.Array init(repeating:count:) init"])
    }

    /// An own initializer hides only calls with its labels on its type.
    @Test func anOwnInitializerDoesNotHideAnotherTypesInitializerWithTheSameLabels() throws {
        try Self.expect(
            """
            extension Array {
                init(minimumCapacity: Int) {
                    self = []
                    reserveCapacity(minimumCapacity)
                }
            }
            func f() -> Int {
                let own = Array<Int>(minimumCapacity: 4)
                let set = Set<Int>(minimumCapacity: 2)
                let dictionary = Dictionary<String, Int>(minimumCapacity: 2)
                let other = Array(repeating: 1, count: 2)
                return own.count + set.count + dictionary.count + other.count
            }

            """, lacks: ["?.Array init(minimumCapacity:) init"],
            has: [
                "?.Set init(minimumCapacity:) init", "?.Dictionary init(minimumCapacity:) init",
                "?.Array init(repeating:count:) init",
            ])
    }

    @Test func anOwnStaticMemberOfAnExtensionOfAProtocolReachedThroughAConformingType() throws {
        try Self.expect(
            """
            extension Collection {
                static var kind: String { "collection" }
                static func describe() -> String { kind }
            }
            func f() -> String { Array<Int>.kind + Set<Int>.describe() + String(Int.max) }

            """, lacks: ["?.Array kind var", "?.Set describe() func"], has: ["?.Int max var"])
    }

    /// The fixture's three files: the declarations are in another file than the uses
    /// (Extensions.swift, Use.swift) and in the same one (SameFile.swift).
    @Test func theFixtureSourcesGiveNoRowForAnOwnMember() throws {
        let rows = try T0130.syntacticRows(try T0130.fixtureSources())
        let own = [
            "?.Array pair(_:_:) func", "?.Array blank var", "?.Array init(twice:) init", "?.Dictionary init(single:_:) init",
        ]
        for row in own { #expect(!rows.contains(row), "own member reported: «\(row)»") }
    }

    // MARK: Controls (pass at the head)

    @Test func theFixtureSourcesKeepTheirFrameworkRowsAndOwnInstanceMembersAreNotReported() throws {
        let rows = try T0130.syntacticRows(try T0130.fixtureSources())
        for row in [
            "?.Array init(repeating:count:) init", "?.Double pi var", "? sorted() func", "? last var", "? contains(_:) func",
            "? merging(_:_:) func", "? dropFirst() func", "? reduce(_:_:) func",
        ] {
            #expect(rows.contains(row), "missing «\(row)» in \(rows.sorted())")
        }
        for name in [
            "average(of:)", "middle", "total()", "spread", "second()", "isLong", "tally(of:)", "keyCount()", "isSingle",
        ] {
            #expect(!rows.contains { $0.split(separator: " ").dropFirst().first.map(String.init) == name }, "\(name) reported")
        }
    }

    @Test func anOwnInstanceMemberOfAConstrainedOrProtocolExtensionIsNotReported() throws {
        try Self.expect(
            """
            extension Array where Element == Double {
                func total() -> Double { reduce(0, +) }
            }
            extension Collection {
                var isLong: Bool { count > 3 }
            }
            func f(values: [Double]) -> Double { values.isLong ? values.total() : values.max() ?? 0 }

            """, lacks: ["? total() func", "? isLong var"], has: ["? max() func", "? reduce(_:_:) func"])
    }
}
