// Task 0164, finding F4 of evidence/W08/0138-0141-review.md: task 0141's own regression on the syntactic
// path of `gikh scan`. Since it, only `static`/`class` functions and identifier-pattern properties of an
// extension hide `T.name`; a TYPE the program declares in an extension of a framework type and a static
// declared with a tuple pattern are reported as untranslated framework members.
//
// Pinned (helpers `T0141.expect`, `T0130.syntacticRows`; rows are `namespace signature kind`):
// - fail at fc71840f: an enum, struct, class, actor or typealias declared directly in an extension of a
//   framework type is left out as `T.Name` and `T.Name(…)`; every identifier of a tuple-pattern static too;
// - pass at fc71840f, must keep passing: the framework's members beside them still get their rows; a static
//   member of a type NESTED in the extension hides nothing (docs/tooling.md; mutation M13 of the review
//   survived the suite); a type nested in an own type's extension hides nothing; a local type hides nothing.

import Testing
import GikhCore

@Suite struct T0164_OwnNestedSyntactic {

    // MARK: Fail at the head

    @Test func aTypeDeclaredInAnExtensionOfAFrameworkTypeIsLeftOut() throws {
        try T0141.expect(
            """
            extension Color {
                enum Brand {
                    static let primary = 1
                }
                struct Shade { var level = 1 }
                final class Cache {}
                actor Mixer {}
                typealias Level = Int
            }
            let a = (Color.Brand.primary, Color.Shade(level: 2), Color.Cache(), Color.Mixer(), Color.Level(3), Font.title)

            """,
            has: ["?.Font title var"],
            lacks: [
                "?.Color Brand var", "?.Color Shade(level:) func", "?.Color Cache() func", "?.Color Mixer() func",
                "?.Color Level(_:) func",
            ])
    }

    @Test func aTypeDeclaredInAnExtensionInsideIfConfigIsLeftOut() throws {
        try T0141.expect(
            """
            extension Color {
                #if os(macOS)
                enum Brand {}
                #endif
            }
            let a = (Color.Brand.self, Color.accentColor)

            """, has: ["?.Color accentColor var"], lacks: ["?.Color Brand var"])
    }

    @Test func everyNameOfATuplePatternStaticIsLeftOut() throws {
        try T0141.expect(
            """
            extension Color {
                static let (dawn, dusk) = (Color.orange, Color.purple)
                static let (first, (second, third)) = (1, (2, 3))
            }
            let a = (Color.dawn, Color.dusk, Color.first, Color.second, Color.third)

            """,
            has: ["?.Color orange var", "?.Color purple var"],
            lacks: [
                "?.Color dawn var", "?.Color dusk var", "?.Color first var", "?.Color second var", "?.Color third var",
            ])
    }

    // MARK: Pass at the head and must keep passing

    /// docs/tooling.md: "a member of a type nested in the extension … hides nothing".
    @Test func aStaticMemberOfATypeNestedInTheExtensionHidesNothing() throws {
        try T0141.expect(
            """
            extension Color {
                enum Brand {
                    static let title = 1
                    static func random(in range: ClosedRange<Int>) -> Int { 0 }
                }
            }
            let a = (Font.title, Int.random(in: 1...6))

            """, has: ["?.Font title var", "?.Int random(in:) func"])
    }

    @Test func aTuplePatternThatIsNotStaticHidesNothing() throws {
        try T0141.expect(
            """
            extension Color {
                var pair: (Int, Int) { let (title, now) = (1, 2); return (title, now) }
            }
            struct Box {
                static let (standard, shared) = (1, 2)
            }
            let (current, pi) = (1, 2)
            let a = (Font.title, Date.now, UserDefaults.standard, URLSession.shared, Calendar.current, Double.pi)

            """,
            has: [
                "?.Font title var", "?.Date now var", "?.UserDefaults standard var", "?.URLSession shared var",
                "?.Calendar current var", "?.Double pi var",
            ])
    }

    @Test func aTypeNestedInAnOwnTypeOrDeeperOrLocalHidesNothing() throws {
        try T0141.expect(
            """
            struct Palette {}
            extension Palette {
                enum Weight {}
            }
            extension Color {
                enum Brand {
                    enum Component {}
                }
                func f() { struct Scale {} }
            }
            let a = (Font.Weight.bold, Calendar.Component.day, Image.Scale.large)

            """, has: ["?.Font Weight var", "?.Calendar Component var", "?.Image Scale var"])
    }
}
