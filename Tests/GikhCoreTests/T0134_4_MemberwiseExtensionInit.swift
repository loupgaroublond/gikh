// Task 0135, first point (finding 4 of the W09 B→C review, evidence/W09/btoc-review.md): the label
// of a memberwise call (docs/b-to-c.md §4.9 rule 3) is not written in English when the call is to
// an `init` declared in an extension of the type. Rules pinned here:
//  * a call `T(…)` / `T.init(…)` whose argument labels (in order, `_` for none) are the signature
//    of an `init` declared in an extension of T, in the same file or another, keeps its labels;
//  * every other labelled call of a memberwise type is rewritten as before: the memberwise call
//    itself (also inside the extension's initializers), and a call of ANOTHER type with the same
//    labels (the rule is per type, not per signature);
//  * without the extension in the target, today's output.
// Not pinned (no decision): a signature that is both an extension `init`'s and a possible
// memberwise call (a stored property with a default value); see the report §5.

import Testing
import GikhCore

@Suite struct T0134_4_MemberwiseExtensionInit {

    static let target = ["memberwise/model.gikh", "memberwise/extension.gikh", "memberwise/use.gikh"]

    @Test func aCallToAnExtensionInitInTheSameFileKeepsItsLabel() throws {
        let file = try T0134.transpile("memberwise/extension.gikh", in: Self.target)
        W09.expectCodeLines(file, try T0134.text("memberwise/extension.expected"))
        #expect(T0134.fallbacks(file) == ["2 id", "3 id", "6 id", "7 id"])
        try T0134.expectSound(file, try T0134.text("memberwise/extension.gikh"))
    }

    @Test func aCallToAnExtensionInitInAnotherFileKeepsItsLabel() throws {
        // The review: `״רעצעפט(id: 1.5)` in Mode C against `init(איידי: Double)` does not compile.
        let file = try T0134.transpile("memberwise/use.gikh", in: Self.target)
        W09.expectCodeLines(file, try T0134.text("memberwise/use.expected"))
        #expect(T0134.fallbacks(file) == ["3 id", "4 id"])
        try T0134.expectSound(file, try T0134.text("memberwise/use.gikh"))
    }

    @Test func theDeclarationsAreRenamedAsBefore() throws {
        let file = try T0134.transpile("memberwise/model.gikh", in: Self.target)
        W09.expectCodeLines(file, try T0134.text("memberwise/model.expected"))
    }

    @Test func withoutTheExtensionEveryLabelIsRewrittenAsToday() throws {
        let file = try T0134.transpile("memberwise/use.gikh", in: ["memberwise/model.gikh", "memberwise/use.gikh"])
        W09.expectCodeLines(file, try T0134.text("memberwise/use.without-extension.expected"))
        #expect(T0134.fallbacks(file) == ["2 id", "3 id", "4 id", "5 id", "6 id"])
    }
}
