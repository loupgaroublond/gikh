// HELD (task 0134 finding 3, `builtin-label`; task 0135 first point): move to
// Tests/GikhCoreTests/T0134_5_FactsFormat.swift when the API below exists, and add its count (9)
// to scripts/test-counts/. Fixtures: Tests/Fixtures/T0134/ (builtins/, memberwise/). Report and
// reasons: evidence/W09/0134-tests-report.md §4 and §5. This file pins a PROPOSAL: the two line
// kinds are not decided (the active suites T0134_3 and T0134_4 pin the behaviour through
// `TargetFacts.scan` and the facts file, whatever the facts carry).
//
// ASSUMED API (additions to `TargetFacts`; nothing existing changes, and the facts of a target
// with no subscript and no `init` in an extension of a memberwise type are byte for byte today's,
// so the locked Tests/Fixtures/W09/held/target/facts.txt and the T0120 fixtures stand):
//
//     extension TargetFacts {
//         /// The label of the first parameter of every `subscript` declared in any file of the
//         /// target, when it has one (`subscript(_ i: Int)` gives nothing). Unique, sorted by
//         /// Unicode scalar values.
//         public var ownSubscriptLabels: [String]
//         /// An `init` declared in an extension of a memberwise type, in any file, whose labels
//         /// cannot be a call of the memberwise initializer.
//         public struct ExtensionInitializer: Hashable, Sendable {
//             /// The type as in ``RenamedProperty/type``.
//             public var type: String
//             /// The Yiddish signature as the `override` rule forms it: `(איידי:)`, `(_:איידי:)`.
//             public var signature: String
//             public init(type: String, signature: String)
//         }
//         /// Unique, sorted by type, then signature, by scalar values.
//         public var extensionInitializers: [ExtensionInitializer]
//     }
//
// `TargetFacts.init` gains `ownSubscriptLabels: [String] = []` and
// `extensionInitializers: [TargetFacts.ExtensionInitializer] = []` after `ownCases:`.
//
// The facts file gains two line kinds after the `own-case` lines, in this order:
// `own-subscript⟶<label>` and `extension-init⟶<type>⟶<signature>`, escaped as before; `parse`
// refuses any other shape with `.malformed(line:)`.
//
// Rules:
//  * P9 `builtin-label`: the label of `x[L: …]` is not rewritten when L is in `ownSubscriptLabels`
//    (as when the file declares a subscript whose first parameter has that label); other
//    subscripts of the target do not matter;
//  * §4.9 rule 3: a call `T(…)`, `T<…>(…)`, `T.init(…)` or `Self(…)` whose argument labels, in
//    order with `_` for an argument without one, form the signature of an `extension-init` of T
//    keeps its labels;
//  * `scan` leaves out an extension `init` whose labels could be a memberwise call: the type's
//    stored properties in order (not `static`, not computed, not a `let` with a value), where a
//    `var` with a default value or an optional type may be left out. Such a call keeps today's
//    conversion (English label): it then compiles as the memberwise call or not at all, never as
//    the other initializer.

import Testing
import GikhCore

@Suite struct T0134_5_FactsFormat {

    static let use = "builtins/use.gikh"
    static let memberwise = ["memberwise/model.gikh", "memberwise/extension.gikh", "memberwise/use.gikh"]

    // MARK: own-subscript

    @Test func theFactsOfATargetWithAKeyPathSubscript() throws {
        let facts = try T0134.facts(["builtins/subscript.gikh", Self.use])
        expectScalars(
            facts.text,
            "gikh-target-facts 1\n"
                + "declared\tג\ndeclared\tד\ndeclared\t\u{05F4}טאבעלע\n"
                + "own-subscript\tשליסל\u{05BE}וועג\n",
            "the facts file")
        #expect(facts.ownSubscriptLabels.map(fp) == [fp("שליסל\u{05BE}וועג")])
    }

    @Test func onlyTheFirstLabelOfASubscriptIsRecordedAndOnlyThatLabelStandsBack() throws {
        // other-subscript.gikh: `subscript(צו:)` and `subscript(_:שליסל־וועג:)`.
        let target = ["builtins/other-subscript.gikh", Self.use]
        let facts = try T0134.facts(target)
        #expect(facts.ownSubscriptLabels.map(fp) == [fp("צו")])
        let file = try T0134.transpile(Self.use, in: target)
        W09.expectCodeLines(file, try T0134.text("builtins/use.expected"))
    }

    @Test func factsBuiltByHandKeepTheLabel() throws {
        let modeB = try T0134.text(Self.use)
        let file = try T0134.transpile(text: modeB, facts: TargetFacts(ownSubscriptLabels: ["שליסל\u{05BE}וועג"]))
        T0134.expectLine(file, 3, "    let ב = ט[שליסל\u{05BE}וועג: 1] + ר[0][שליסל\u{05BE}וועג: ק]")
        let other = try T0134.transpile(text: modeB, facts: TargetFacts(ownSubscriptLabels: ["צו"]))
        T0134.expectLine(other, 3, "    let ב = ט[keyPath: 1] + ר[0][keyPath: ק]")
    }

    // MARK: extension-init

    @Test func theFactsOfTheMemberwiseTarget() throws {
        let facts = try T0134.facts(Self.memberwise)
        let lines = W09.lines(facts.text)
        #expect(
            lines.suffix(2).map(fp) == [
                fp("extension-init\t\u{05F4}רעצעפט\t(_:איידי:)"), fp("extension-init\t\u{05F4}רעצעפט\t(איידי:)"),
            ])
        #expect(lines.filter { $0.hasPrefix("memberwise\t") }.map(fp)
            == [fp("memberwise\t\u{05F4}רעצעפט"), fp("memberwise\t\u{05F4}פונקט")])
        #expect(lines.filter { $0.hasPrefix("own-subscript\t") } == [])
        #expect(
            facts.extensionInitializers.map { fp($0.type) + fp($0.signature) } == [
                fp("\u{05F4}רעצעפט") + fp("(_:איידי:)"), fp("\u{05F4}רעצעפט") + fp("(איידי:)"),
            ])
    }

    @Test func factsBuiltByHandKeepTheCall() throws {
        let modeB = try T0134.text("memberwise/use.gikh")
        var facts = TargetFacts(
            properties: [
                TargetFacts.RenamedProperty(type: "\u{05F4}רעצעפט", yiddish: "איידי", english: "id"),
                TargetFacts.RenamedProperty(type: "\u{05F4}פונקט", yiddish: "איידי", english: "id"),
            ], memberwiseTypes: ["\u{05F4}רעצעפט", "\u{05F4}פונקט"])
        facts.extensionInitializers = [TargetFacts.ExtensionInitializer(type: "\u{05F4}רעצעפט", signature: "(איידי:)")]
        let file = try T0134.transpile(text: modeB, facts: facts)
        T0134.expectLine(file, 2, "    let א = \u{05F4}רעצעפט(איידי: 1.5)")
        T0134.expectLine(file, 4, "    let ג = \u{05F4}פונקט(id: 3)", "another type with the same labels")
        T0134.expectLine(file, 5, "    let ד = \u{05F4}רעצעפט.init(איידי: 2.5)")
        T0134.expectLine(file, 6, "    let ה = \u{05F4}רעצעפט(4, id: 5)", "no such extension init in these facts")
    }

    @Test func anExtensionInitThatCouldBeTheMemberwiseCallIsLeftOut() throws {
        // `נאמען` has a default value, so `״רעצעפט(איידי: 1)` can be the memberwise initializer:
        // the call keeps today's conversion. `(נאמען:)` cannot be one (`איידי` has no default).
        let modeB = """
            סטרוקטור ״רעצעפט: ״אידענטיפיצירבאר {
                בייטל איידי: Int
                בייטל נאמען: Int = 0
                בייטל אפשר: Int?
                לאז פעסט = 1
                סטאטיש בייטל אלע = 0
                בייטל גרייס: Int { 0 }
            }
            פארלענגערונג ״רעצעפט {
                אנהייב(איידי: Double) { זיך = ״רעצעפט(איידי: Int(איידי), נאמען: 1) }
                אנהייב(איידי: Double, אפשר: Double) { זיך = ״רעצעפט(איידי: Int(איידי)) }
                אנהייב(נאמען: Double) { זיך = ״רעצעפט(איידי: 0) }
                אנהייב(איידי: Double, פעסט: Int) { זיך = ״רעצעפט(איידי: 0) }
            }
            לאז א = ״רעצעפט(איידי: 1)
            לאז ב = ״רעצעפט(נאמען: 1.5)

            """
        let scanned = try TargetFacts.scan([(path: "/fixtures/a.gikh", text: modeB)], dictionaries: try T0134.dictionaries())
        let facts = try TargetFacts.parse(scanned.text)
        #expect(
            facts.extensionInitializers.map { fp($0.type) + fp($0.signature) } == [
                fp("\u{05F4}רעצעפט") + fp("(איידי:פעסט:)"), fp("\u{05F4}רעצעפט") + fp("(נאמען:)"),
            ])
        let file = try T0134.transpile(text: modeB, facts: facts)
        T0134.expectLine(file, 15, "let א = \u{05F4}רעצעפט(id: 1)")
        T0134.expectLine(file, 16, "let ב = \u{05F4}רעצעפט(נאמען: 1.5)")
    }

    // MARK: The file

    @Test func theNewLinesReadBack() throws {
        for target in [["builtins/subscript.gikh", Self.use], ["builtins/other-subscript.gikh", Self.use], Self.memberwise] {
            let scanned = try TargetFacts.scan(
                try target.map { (path: "/fixtures/\($0)", text: try T0134.text($0)) },
                dictionaries: try T0134.dictionaries())
            #expect(try TargetFacts.parse(scanned.text) == scanned)
        }
        let text = "gikh-target-facts 1\nown-case\tא\nown-subscript\tב\nextension-init\t\u{05F4}ג\t(ד:)\n"
        let facts = try TargetFacts.parse(text)
        #expect(facts.ownSubscriptLabels.map(fp) == [fp("ב")])
        #expect(facts.extensionInitializers == [TargetFacts.ExtensionInitializer(type: "\u{05F4}ג", signature: "(ד:)")])
        expectScalars(facts.text, text, "written back")
    }

    @Test func factsWithoutTheNewKindsAreWrittenAsBefore() throws {
        // The locked facts fixtures (W09 held/target/facts.txt, T0120) must not change.
        let facts = try T0134.facts(["own-protocol/model.gikh", "own-protocol/main.gikh"])
        #expect(facts.ownSubscriptLabels == [] && facts.extensionInitializers == [])
        #expect(!facts.text.contains("own-subscript") && !facts.text.contains("extension-init"))
        #expect(TargetFacts.empty.text == "gikh-target-facts 1\n")
    }

    @Test(arguments: [
        ("gikh-target-facts 1\nown-subscript\n", 2), ("gikh-target-facts 1\nown-subscript\tא\tב\n", 2),
        ("gikh-target-facts 1\nextension-init\tא\n", 2), ("gikh-target-facts 1\nextension-init\tא\t\n", 2),
        ("gikh-target-facts 1\nown-subscript\tא\nown-case\tב\n", 3),
        ("gikh-target-facts 1\nextension-init\tא\t(ב:)\nown-subscript\tג\n", 3),
    ])
    func malformedNewLinesAreRefused(_ text: String, _ line: Int) {
        do {
            _ = try TargetFacts.parse(text)
            Issue.record("expected malformed(line: \(line)) for \(fp(text))")
        } catch {
            #expect(error == .malformed(line: line), "\(fp(text))")
        }
    }
}
