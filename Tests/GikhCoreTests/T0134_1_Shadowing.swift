// Task 0134, finding 1 of the W09 B→C review (evidence/W09/btoc-review.md; D-0098, D-0096 choice
// 5): which declaration a bare name refers to, for P7(d) (the uses of a renamed property,
// docs/b-to-c.md §4.9 rule 2) and P8 (the implicit names, §4.13) alike. Rules pinned here:
//  * in a condition list (`guard`, `if`, `while`), a binding (`let X = …`, `case let X? = …`)
//    shadows X in every LATER condition of the list; not in an earlier condition and not in its
//    own initializer;
//  * an `if` or `while` binding also shadows in the body, not in the `else` branch; a `guard`
//    binding shadows in the rest of the enclosing block, not in the guard's own `else` block;
//  * the pattern of a `case` item, of a `catch` item and of a `for` shadows its own `where` clause
//    (and the statements or body, as before); a `where` clause of an item that does not bind the
//    name refers to the property; the sequence of a `for` is outside its pattern;
//  * P8 follows the same scopes: no binding is inserted when every reference to the implicit name
//    is shadowed (an unused `catch let` is a warning, an error in the builds), and one is inserted
//    when a reference is outside the shadowing binding's scope.
// Both directions are pinned in one fixture each, so "never rewrite" and "always rewrite" fail.

import Testing
import GikhCore

@Suite struct T0134_1_Shadowing {

    static func transpile(_ name: String) throws -> ModeCFile {
        try T0134.transpile("\(name).gikh", in: ["\(name).gikh"])
    }

    // MARK: P7(d)

    @Test func aBindingShadowsTheLaterConditionsAndAWhereClause() throws {
        let file = try Self.transpile("shadowing")
        W09.expectCodeLines(file, try T0134.text("shadowing.expected"))
    }

    @Test func everyUnshadowedUseHasOneFallbackEntryAndNoOther() throws {
        let file = try Self.transpile("shadowing")
        #expect(
            T0134.fallbacks(file) == [
                "2 id", "5 id", "9 id", "9 id", "13 id", "16 id", "16 id", "16 id", "17 id", "20 id", "21 id",
                "26 id", "26 id", "32 id", "33 id", "34 id", "41 id", "42 id",
            ])
        #expect(T0134.inserted(file) == [])
    }

    @Test func theShadowingFixtureIsSoundAndRoundTrips() throws {
        let modeB = try T0134.text("shadowing.gikh")
        try T0134.expectSound(try Self.transpile("shadowing"), modeB)
    }

    @Test func theReviewsTwoFunctions() throws {
        // The reproduction of finding 1, in the fixture's words: English prints `500 500`, the
        // head's Mode C `-1 -1`.
        let modeB = """
            סטרוקטור ״רעצעפט: ״אידענטיפיצירבאר {
                בייטל איידי: Int
                פונקציע קלייב(אנדער: Int?) -> Int {
                    היטער לאז איידי = אנדער, איידי > 100 אנדערש { צוריק -1 }
                    צוריק איידי
                }
                פונקציע טרעף(אנדער: Int?) -> Int {
                    וועקסל אנדער {
                    פאל לאז איידי? וואו איידי > 100: צוריק איידי
                    שטאנדארט: צוריק -1
                    }
                }
            }

            """
        let facts = try TargetFacts.scan([(path: "/fixtures/a.gikh", text: modeB)], dictionaries: try T0134.dictionaries())
        let file = try T0134.transpile(text: modeB, facts: facts)
        T0134.expectLine(file, 4, "        guard let איידי = אנדער, איידי > 100 else { return -1 }")
        T0134.expectLine(file, 9, "        case let איידי? where איידי > 100: return איידי")
        #expect(T0134.fallbacks(file) == ["2 id"])
    }

    // MARK: P8

    @Test func anImplicitNameShadowedInItsConditionListGetsNoBinding() throws {
        let file = try Self.transpile("implicit-shadowing")
        W09.expectCodeLines(file, try T0134.text("implicit-shadowing.expected"))
    }

    @Test func onlyTheReferencedImplicitNamesAreInserted() throws {
        let file = try Self.transpile("implicit-shadowing")
        let name = fp("טעות")
        let let_ = fp("let")
        #expect(
            T0134.inserted(file) == [
                "18 \(let_)", "18 \(name)", "21 \(let_)", "21 \(name)", "24 \(let_)", "24 \(name)", "27 \(let_)",
                "27 \(name)", "42 \(fp("("))", "42 \(fp("נייע\u{05BE}ווערט"))", "42 \(fp(")"))",
            ])
        #expect(T0134.fallbacks(file) == [])
    }

    @Test func theImplicitFixtureIsSoundAndRoundTrips() throws {
        let modeB = try T0134.text("implicit-shadowing.gikh")
        try T0134.expectSound(try Self.transpile("implicit-shadowing"), modeB)
    }
}
