// Task 0121, R2 (D-0083 item 2, widening D-0081 item 6): `gikh audit` keeps the row of an
// initializer called through type sugar when the call spells an English label:
// `[Int](repeating:count:)`, `[String: Int](uniqueKeysWithValues:)`, `Int?(…)`. Today the lexer
// finds no name at `[` and drops the occurrence.
// API: `AuditReport.droppingUnspelledInitializers(_:modeCTexts:)` (public since W08).
//
// Measured with `xcrun swiftc -index-file` on Swift 6.4.2 (report §2): a call through `[T]` or
// `[K: V]` records the constructor occurrence at the `[` with roles 65540 (reference, no `call`
// bit), kind 22. `Int?(nilLiteral: ())` records no constructor occurrence at all (only `Int` as a
// type); the two `?` cases below are made-up occurrences at the type's first scalar, pinning only
// that the lexer reads past a sugared optional type, as D-0083 item 2 names it.
//
// The other direction: labels written inside the sugar (a tuple type's element labels) are not
// the call's labels, and a label written after the call by another call does not count.

import Foundation
import Testing
import GikhCore

private let header = T0121.header

private let sugarCases: [T0121InitializerCase] = [
    // Kept.
    T0121InitializerCase(
        label: "array sugar",
        text: header + "let a = [Int](repeating: 1, count: 2)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "dictionary sugar",
        text: header + "let b = [String: Int](uniqueKeysWithValues: [])\n",
        line: 2, at: "[", initializer: "init(uniqueKeysWithValues:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "nested array sugar",
        text: header + "let c = [[Int]](repeating: [], count: 1)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "dictionary sugar with an array value",
        text: header + "let j = [String: [Int]](minimumCapacity: 2)\n",
        line: 2, at: "[", initializer: "init(minimumCapacity:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "dictionary sugar with an optional value",
        text: header + "let x = [String: Int?](minimumCapacity: 1)\n",
        line: 2, at: "[", initializer: "init(minimumCapacity:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "array of a tuple type",
        text: header + "let t = [(Int, Int)](repeating: (0, 0), count: 2)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "array sugar, the label on the next line",
        text: header + "let i = [Int](\n    repeating: 3, count: 4)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "array sugar, a comment before the argument list",
        text: header + "let w = [Int] /* ) */ (repeating: 1, count: 2)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "array sugar inside try and parentheses",
        text: header + "let y = (try [Int](repeating: 1, count: 2))\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "optional sugar (made-up occurrence)",
        text: header + "let d = Int?(nilLiteral: ())\n",
        line: 2, at: "Int", initializer: "init(nilLiteral:)", roles: 65540, kept: true),
    T0121InitializerCase(
        label: "optional array sugar (made-up occurrence)",
        text: header + "let e = [Int]?(nilLiteral: ())\n",
        line: 2, at: "[", initializer: "init(nilLiteral:)", roles: 65540, kept: true),
    // Kept already at the head (control): the occurrence `[Int].init(…)` records at `init`.
    T0121InitializerCase(
        label: "explicit .init after array sugar, at init",
        text: header + "let h = [Int].init(repeating: 0, count: 1)\n",
        line: 2, at: "init", initializer: "init(repeating:count:)", roles: 73764, kept: true),
    // Dropped. The initializer names are made up so that a wrong reading would keep them.
    T0121InitializerCase(
        label: "labels only inside the sugar, as a tuple type's element labels",
        text: header + "let k = [(count: Int, repeating: Int)](xs)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: false),
    T0121InitializerCase(
        label: "the label spelled only by a later call's trailing closure",
        text: header + "let z = [Int](xs).map { g(count: $0) }\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: false),
    T0121InitializerCase(
        label: "the label spelled only by the next statement",
        text: header + "let u = [Int](xs)\nlet v = f(count: 2)\n",
        line: 2, at: "[", initializer: "init(repeating:count:)", roles: 65540, kept: false),
]

@Suite struct T0121_2_AuditTypeSugar {

    @Test(arguments: sugarCases)
    func aCallThroughTypeSugarIsKeptExactlyWhenItSpellsAnEnglishLabel(_ testCase: T0121InitializerCase) throws {
        try testCase.check()
    }

    @Test func theDecisionsHoldWithAllCallsInOneFile() throws {
        try T0121InitializerCase.checkInOneFile(sugarCases)
    }
}
