// Task 0134, finding 3 of the W09 B→C review (evidence/W09/btoc-review.md; D-0098): P9 to P11
// (docs/b-to-c.md §4.14 to §4.16) stand back for the program's own declarations in ANY file of the
// target, not only in the file converted. Rules pinned here:
//  * `tuple-label` (P11): a name in the target facts' declared names is left Yiddish, each name
//    for itself; a parameter, a local or a closure parameter of that name in another file does not
//    count (no other file can refer to it);
//  * `attribute` (P10): an attribute whose name the target declares is left Yiddish;
//  * `builtin-label` (P9): the label stays Yiddish when a file of the target declares a subscript
//    whose first parameter has that label (how the facts carry this is not pinned here: the tests
//    go through `TargetFacts.scan` and the facts file; the proposed line kind is pinned in the held
//    suite Tests/Fixtures/T0134/held/T0134_5_FactsFormat.swift.txt);
//  * a target that declares none of this is converted as today.

import Testing
import GikhCore

@Suite struct T0134_3_BuiltinsAcrossFiles {

    static let use = "builtins/use.gikh"

    static func transpile(with others: [String]) throws -> ModeCFile {
        try T0134.transpile(use, in: others.map { "builtins/\($0).gikh" } + [use])
    }

    @Test func aTargetWithoutOwnDeclarationsIsConvertedAsToday() throws {
        let file = try Self.transpile(with: [])
        W09.expectCodeLines(file, try T0134.text("builtins/use.expected"))
        #expect(
            T0134.fallbacks(file) == ["2 element", "2 offset", "3 keyPath", "3 keyPath", "4 element", "7 escaping"])
        try T0134.expectSound(file, try T0134.text(Self.use))
    }

    @Test func parametersAndLocalsOfAnotherFileDoNotCount() throws {
        let file = try Self.transpile(with: ["parameters"])
        W09.expectCodeLines(file, try T0134.text("builtins/use.expected"))
    }

    @Test func ownPropertiesInAnotherFileKeepTheirNames() throws {
        // The review: `h.element + h.offset` of a project struct declared in another file became
        // English in Mode C while the struct declares the Yiddish names (a compile error).
        let file = try Self.transpile(with: ["properties"])
        T0134.expectLine(file, 2, "    let א = ה.עלעמענט + ה.פאררוקונג")
        T0134.expectLine(file, 4, "    let ג = \\\u{05F4}האלטער.עלעמענט")
        #expect(T0134.fallbacks(file) == ["3 keyPath", "3 keyPath", "7 escaping"])
    }

    @Test func eachTupleLabelIsDecidedForItself() throws {
        let file = try Self.transpile(with: ["element-only"])
        T0134.expectLine(file, 2, "    let א = ה.עלעמענט + ה.offset")
        T0134.expectLine(file, 4, "    let ג = \\\u{05F4}האלטער.עלעמענט")
        #expect(T0134.fallbacks(file) == ["2 offset", "3 keyPath", "3 keyPath", "7 escaping"])
    }

    @Test func anOwnTypeNamedLikeAnAttributeInAnotherFileKeepsTheAttribute() throws {
        let file = try Self.transpile(with: ["wrapper"])
        T0134.expectLine(file, 7, "func ד(_ פ: @אנטלויפנדיק () -> Int) -> Int { פ() }")
        #expect(T0134.fallbacks(file) == ["2 element", "2 offset", "3 keyPath", "3 keyPath", "4 element"])
    }

    @Test func anOwnKeyPathSubscriptInAnotherFileKeepsTheLabel() throws {
        // The review: an own `subscript(keyPath:)` in another file; English prints `own`, the
        // head's Mode C calls the compiler's `[keyPath:]` and prints `n`.
        let file = try Self.transpile(with: ["subscript"])
        T0134.expectLine(file, 3, "    let ב = ט[שליסל\u{05BE}וועג: 1] + ר[0][שליסל\u{05BE}וועג: ק]")
        #expect(T0134.fallbacks(file) == ["2 element", "2 offset", "4 element", "7 escaping"])
    }

    @Test func aTargetThatDeclaresAllOfItKeepsEveryName() throws {
        let file = try Self.transpile(with: ["properties", "subscript", "wrapper"])
        W09.expectCodeLines(file, try T0134.text("builtins/use.own.expected"))
        W09.expectNoRewrite(file)
        try T0134.expectSound(file, try T0134.text(Self.use))
    }
}
