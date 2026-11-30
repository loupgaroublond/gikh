// Task 0121, R3 (D-0083 item 2): the syntactic scan (TL §3.4, no build) sees a call whose callee
// is type sugar. `[Int](repeating: 0, count: 2)` is a call to `Array<Int>.init(repeating:count:)`
// and `[String: Double](uniqueKeysWithValues: …)` one to `Dictionary`'s; today they give no row
// at all, and the type names inside the sugar are not counted either.
//
// Pinned, as for the specialized call `Array<Int>(…)` (W08R_4): the initializer row is
// `?.Array init(<labels>) init` / `?.Dictionary init(<labels>) init` / `?.Optional init(<labels>)
// init`, the namespace being the type the sugar stands for, so that the status lookup against the
// manifest (a namespace whose last component is the type) works as for the spelled-out form; and
// each type name inside the sugar is `? <T> type`.
// Not pinned (a choice for DECISIONS.md, see the report): whether `? Array type` /
// `? Dictionary type` / `? Optional type` rows appear, since Mode B never spells those names.
//
// The other direction: an array literal of values is not a type, and gives no `?.Array` row and
// no type row for its element.

import Foundation
import Testing
import GikhCore

@Suite struct T0121_4_ScanTypeSugar {

    static func rows(_ text: String) throws -> Set<String> {
        let resolution = try SyntacticResolution(sources: [SourceText(text: text, file: "Sources/App/g.swift")]).resolve()
        return Set(resolution.symbols.map { "\($0.namespace.path) \($0.english.text) \($0.kind.rawValue)" })
    }

    static func expectRows(_ text: String, contain expected: [String], sourceLocation: Testing.SourceLocation = #_sourceLocation)
        throws
    {
        let rows = try rows(text)
        for row in expected where !rows.contains(row) {
            Issue.record("missing «\(row)»; the scan gave: \(rows.sorted())", sourceLocation: sourceLocation)
        }
    }

    @Test func anArraySugarCall() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let a = [UInt](repeating: 0, count: 2)\n    return a.count\n}\n",
            contain: ["?.Array init(repeating:count:) init", "? UInt type"])
    }

    @Test func aDictionarySugarCall() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let b = [String: Double](uniqueKeysWithValues: [])\n    return b.count\n}\n",
            contain: ["?.Dictionary init(uniqueKeysWithValues:) init", "? String type", "? Double type"])
    }

    @Test func aNestedArraySugarCall() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let c = [[Float]](repeating: [], count: 1)\n    return c.count\n}\n",
            contain: ["?.Array init(repeating:count:) init", "? Float type"])
    }

    @Test func aDictionarySugarCallWithAnArrayValue() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let j = [Character: [UInt8]](minimumCapacity: 2)\n    return j.count\n}\n",
            contain: ["?.Dictionary init(minimumCapacity:) init", "? Character type", "? UInt8 type"])
    }

    @Test func anArraySugarCallInsideTryAndParentheses() throws {
        try Self.expectRows(
            "func f() throws -> Int {\n    let s = (try [Int16](repeating: 0, count: 2))\n    return s.count\n}\n",
            contain: ["?.Array init(repeating:count:) init", "? Int16 type"])
    }

    @Test func anExplicitInitAfterArraySugar() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let h = [Int32].init(repeating: 0, count: 1)\n    return h.count\n}\n",
            contain: ["?.Array init(repeating:count:) init", "? Int32 type"])
    }

    @Test func anOptionalSugarCall() throws {
        try Self.expectRows(
            "func f() -> Int? {\n    let d = Int64?(nilLiteral: ())\n    return d.map { Int($0) }\n}\n",
            contain: ["?.Optional init(nilLiteral:) init", "? Int64 type"])
    }

    /// The sugared call and the spelled-out one give the same initializer row.
    @Test func theSugaredAndTheSpelledOutCallGiveTheSameInitializerRow() throws {
        let sugared = try Self.rows("func f() -> Int {\n    let a = [Int](repeating: 0, count: 2)\n    return a.count\n}\n")
        let spelled = try Self.rows("func f() -> Int {\n    let a = Array<Int>(repeating: 0, count: 2)\n    return a.count\n}\n")
        let sugaredInits = sugared.filter { $0.hasSuffix(" init") }
        let spelledInits = spelled.filter { $0.hasSuffix(" init") }
        #expect(!sugaredInits.isEmpty && sugaredInits == spelledInits, "sugared: \(sugaredInits); spelled: \(spelledInits)")
    }

    // Controls (pass at the head).

    /// An array literal of values is not a type.
    @Test func anArrayLiteralOfValuesGivesNoSugarRows() throws {
        let rows = try Self.rows(
            "func f(one: Int, two: Int) -> Int {\n    let z = [one].count + [one, two].count\n    return z\n}\n")
        #expect(!rows.contains { $0.hasPrefix("?.Array ") }, "\(rows.sorted())")
        #expect(!rows.contains("? one type"), "\(rows.sorted())")
    }

    /// Sugar in a type position already gives the element's type row.
    @Test func sugarInATypePositionGivesTheElementType() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let h: [Character] = []\n    return h.count\n}\n", contain: ["? Character type"])
    }
}
