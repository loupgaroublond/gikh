// Task 0116, F4: the syntactic scan (TL §3.4, no build) sees a call through a generic
// specialization. `Dictionary<String, Int>(uniqueKeysWithValues: …)` is "a call whose callee is a
// capitalized name `T(…)`" with generic arguments, so it gives `? Dictionary type` and
// `?.Dictionary init(uniqueKeysWithValues:) init`, as the call without `<…>` does; the generic
// arguments are still type names. The same for `T<…>.init(…)` and a static member `T<…>.f(…)`.

import Foundation
import Testing
import GikhCore

@Suite struct W08R_4_GenericSpecialization {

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

    @Test func aSpecializedCallWithTwoGenericArguments() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let a = Dictionary<String, Int>(uniqueKeysWithValues: [(\"a\", 1)])\n    return a.count\n}\n",
            contain: [
                "? Dictionary type", "?.Dictionary init(uniqueKeysWithValues:) init", "? String type", "? Int type",
            ])
    }

    @Test func aSpecializedCallWithOneGenericArgument() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let c = Array<Int>(repeating: 0, count: 2)\n    return c.count\n}\n",
            contain: ["? Array type", "?.Array init(repeating:count:) init", "? Int type"])
    }

    @Test func aSpecializedCallInsideTryAndParentheses() throws {
        try Self.expectRows(
            "func f() throws -> Int {\n    let s = (try Set<String>(minimumCapacity: 4))\n    return s.count\n}\n",
            contain: ["? Set type", "?.Set init(minimumCapacity:) init"])
    }

    @Test func aSpecializedCallWithATrailingClosure() throws {
        try Self.expectRows(
            "func f() async -> Int {\n    await Task<Int, Never> { 1 }.value\n}\n",
            contain: ["? Task type", "?.Task init(_:) init", "? Never type"])
    }

    @Test func aSpecializedExplicitInit() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let d = Dictionary<String, Int>.init(minimumCapacity: 2)\n    return d.count\n}\n",
            contain: ["? Dictionary type", "?.Dictionary init(minimumCapacity:) init"])
    }

    @Test func aSpecializedStaticMemberCall() throws {
        try Self.expectRows(
            "func f() -> Int? {\n    let o = Optional<Int>.some(1)\n    return o\n}\n",
            contain: ["? Optional type", "?.Optional some(_:) func"])
    }

    /// Control: the unspecialized call gives the rows (passes at the W08 head).
    @Test func theUnspecializedCallGivesTheSameRows() throws {
        try Self.expectRows(
            "func f() -> Int {\n    let a = Dictionary(uniqueKeysWithValues: [(\"a\", 1)])\n    return a.count\n}\n",
            contain: ["? Dictionary type", "?.Dictionary init(uniqueKeysWithValues:) init"])
    }
}
