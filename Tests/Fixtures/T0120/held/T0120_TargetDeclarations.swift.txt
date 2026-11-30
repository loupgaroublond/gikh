// HELD (task 0120, findings F1 and F3 across files; D-0080 item 1): move to
// Tests/GikhCoreTests/T0120_TargetDeclarations.swift when the API below and W09's `TargetFacts`
// (Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt) exist, and add its count (9) to
// scripts/test-counts/. Fixtures: Tests/Fixtures/T0120/held/<target>/ (one folder per target).
// Rules: evidence/W09/btoc-tests-report.md §7.
//
// ASSUMED API: W09's `TargetFacts`, extended with three lists the same prepass collects (the
// target-wide declared names of D-0080). `TargetFacts.init` gains the parameters
// `declaredNames: [String] = []`, `ownMembers: [TargetFacts.OwnMember] = []`, `ownCases: [String] = []`
// after the existing ones.
//
//     extension TargetFacts {
//         /// Every name declared at file scope or directly in a member block (of any type,
//         /// extension or nested type), in any file of the target: functions, each identifier
//         /// binding of a `var`/`let`, enum cases, types, typealiases, associated types. Not
//         /// parameters, locals, closure parameters or generic parameters (no other file can
//         /// refer to them). Unique, sorted by Unicode scalar values.
//         public var declaredNames: [String]
//         /// Member declarations without `override` (an `init`: without `override`/`required`), in
//         /// any file: the kind (`func`, `init`, `var`) and the Yiddish signature exactly as the
//         /// `override` rule forms it (docs/b-to-c.md §4.7: `צייכן(_:)`, `(ראם:)`, a var's name).
//         /// Unique, sorted by kind, then signature, by scalar values.
//         public var ownMembers: [OwnMember]
//         public struct OwnMember: Hashable, Sendable {
//             public var kind: String
//             public var signature: String
//             public init(kind: String, signature: String)
//         }
//         /// The names of enum cases and of `static`/`class` members (variables and functions)
//         /// declared in member blocks, in any file. Unique, sorted by scalar values.
//         public var ownCases: [String]
//     }
//
// The facts file gains three line kinds after the `memberwise` lines, in this order:
// `declared⟶<name>`, `own-member⟶<kind>⟶<signature>` (kind one of func, init, var) and
// `own-case⟶<name>`, escaped as before; `parse` refuses any other shape with `.malformed(line:)`.
//
// The rules, with the facts in `ModeCDictionaries.targetFacts` (with `.empty` they behave as
// today, per file):
//  * F1 `variadic`: a call `N(…)` or `x.N(…)` is not rewritten when N is in `declaredNames` (as
//    when the file declares N); a qualified call `״גיך.N(…)` is (T0120_QualifiedVariadic);
//  * F3 `override`: a member is not rewritten when `ownMembers` has its kind and signature (as when
//    the file declares it without `override`);
//  * F3 `enum-case-pattern`: `.N` and `T.N` in a pattern are not rewritten when N is in `ownCases`
//    (as when the file declares a case or a static member named N; T0120_OwnStaticMembers).

import Testing
import GikhCore

@Suite struct T0120_TargetDeclarations {

    static func modeB(_ path: String) throws -> String { try T0120.text("held/\(path)") }

    /// The facts of the target made of `files` (paths under held/), in that order.
    static func facts(_ files: [String]) throws -> TargetFacts {
        try TargetFacts.scan(
            try files.map { (path: "/fixtures/\($0)", text: try modeB($0)) }, dictionaries: try T0120.dictionaries())
    }

    static func transpile(_ file: String, in target: [String], facts: TargetFacts? = nil) throws -> ModeCFile {
        var dictionaries = try T0120.dictionaries()
        dictionaries.targetFacts = try facts ?? Self.facts(target)
        return try T0120.transpile(try modeB(file), dictionaries: dictionaries)
    }

    static let member = ["variadic-member/logger.gikh", "variadic-member/main.gikh"]
    static let topLevel = ["variadic-top/tools.gikh", "variadic-top/uses.gikh"]
    static let override = ["override/base.gikh", "override/sub.gikh"]
    static let enums = ["enums/models.gikh", "enums/main.gikh"]

    // MARK: F1

    @Test func aMethodNamedLikeTheVariadicInAnotherFileKeepsItsCalls() throws {
        // The review's probe v2/b: `דרוקן(1, 2)` in an extension means `self.דרוקן`, declared in
        // the other file; Swift's `print` would compile and change the meaning. The top-level call
        // stays Yiddish too (loud: the coarse rule, as within one file); the qualified call is
        // the library's.
        let file = try Self.transpile("variadic-member/main.gikh", in: Self.member)
        T0104.expectCodeLines(file, try Self.modeB("variadic-member/main.expected"))
        #expect(
            T0120.rewrittenRows(file) == [
                T0120.row(.module, 6, 1, 5, 1, "_גיך", "\u{05F4}גיך"),
                T0120.row(.fallback, 6, 9, 5, 6, "print", "דרוקן"),
            ])
        try T0104.expectRoundTrip(
            try Self.modeB("variadic-member/main.gikh"),
            dictionaries: {
                var d = try T0120.dictionaries()
                d.targetFacts = try Self.facts(Self.member)
                return d
            }())
    }

    @Test func aTopLevelFunctionInAnotherFileKeepsItsCallsButParametersDoNotCount() throws {
        // tools.gikh declares a top-level `דרוקן` and a parameter `לאג`: the first blocks the
        // rewrite in uses.gikh, the second does not.
        let file = try Self.transpile("variadic-top/uses.gikh", in: Self.topLevel)
        T0104.expectCodeLines(file, try Self.modeB("variadic-top/uses.expected"))
        let facts = try Self.facts(Self.topLevel)
        let names = facts.declaredNames.map(fp)
        #expect(names.contains(fp("דרוקן")) && names.contains(fp("ג")))
        #expect(!names.contains(fp("לאג")) && !names.contains(fp("ק")), "a parameter and a local")
    }

    // MARK: F3

    @Test func anOwnClassHierarchySplitOverFilesIsNotRewritten() throws {
        // The review's probe o2: the base class in another file declares `צייכן(_:)` and
        // `איז־רעדאקטירבאר`; `רוק(צו:)` is not declared by the program and is Kit.View's.
        let file = try Self.transpile("override/sub.gikh", in: Self.override)
        T0104.expectCodeLines(file, try Self.modeB("override/sub.expected"))
        #expect(T0120.rewrittenRows(file) == [
            T0120.row(.fallback, 5, 19, 4, 24, "move", "רוק"),
            T0120.row(.fallback, 5, 24, 4, 28, "to", "צו"),
        ])
    }

    @Test func anOwnEnumAndAnOwnStaticMemberInAnotherFileAreNotRewritten() throws {
        // The review's probe e1 (own enum in another file) and e3 across files (own static member).
        let file = try Self.transpile("enums/main.gikh", in: Self.enums)
        T0104.expectCodeLines(file, try Self.modeB("enums/main.expected"))
        #expect(T0120.rewrittenRows(file) == [T0120.row(.fallback, 12, 21, 11, 15, "front", "פארנט")])
    }

    @Test func withEmptyFactsEachFileIsConvertedAsToday() throws {
        // Guard: the per-file rules (what the review reproduced).
        let main = try Self.transpile("variadic-member/main.gikh", in: Self.member, facts: .empty)
        expectScalars(T0104.codeLines(main.text)[1], "    func לויפן() { print(1, 2) }", "F1 as reproduced")
        let sub = try Self.transpile("override/sub.gikh", in: Self.override, facts: .empty)
        expectScalars(T0104.codeLines(sub.text)[1], "    override func draw(_ ר: Int) {}", "F3 override as reproduced")
        let enums = try Self.transpile("enums/main.gikh", in: Self.enums, facts: .empty)
        expectScalars(T0104.codeLines(enums.text)[2], "    case .horizontal: break", "F3 enum as reproduced")
    }

    // MARK: The facts

    @Test func theFactsOfTheOverrideTarget() throws {
        let facts = try Self.facts(Self.override)
        expectScalars(
            facts.text,
            "gikh-target-facts 1\n"
                + "declared\tאיז\u{05BE}רעדאקטירבאר\ndeclared\tצייכן\ndeclared\tרוק\n"
                + "declared\t\u{05F4}אונטער\ndeclared\t\u{05F4}באזיס\n"
                + "own-member\tfunc\tצייכן(_:)\nown-member\tvar\tאיז\u{05BE}רעדאקטירבאר\n",
            "the facts file")
    }

    @Test func theFactsOfTheEnumTarget() throws {
        let facts = try Self.facts(Self.enums)
        #expect(facts.ownCases.map(fp) == ["אויבן", "האריזאנטאל", "ווערטיקאל"].map(fp))
        #expect(facts.ownMembers.map { $0.kind + " " + $0.signature }.map(fp) == ["var אויבן"].map(fp))
        #expect(facts.declaredNames.map(fp) == ["אויבן", "האריזאנטאל", "ווערטיקאל", "פ", "\u{05F4}פאזע", "\u{05F4}ריכטונג"].map(fp))
    }

    @Test func theNewLinesReadBack() throws {
        for target in [Self.member, Self.topLevel, Self.override, Self.enums] {
            let facts = try Self.facts(target)
            #expect(try TargetFacts.parse(facts.text) == facts)
        }
    }

    @Test(arguments: [
        ("gikh-target-facts 1\ndeclared\tא\tב\n", 2), ("gikh-target-facts 1\nown-member\tsubscript\tא\n", 2),
        ("gikh-target-facts 1\nown-member\tfunc\n", 2), ("gikh-target-facts 1\nown-case\n", 2),
    ])
    func malformedDeclarationLinesAreRefused(_ text: String, _ line: Int) {
        do {
            _ = try TargetFacts.parse(text)
            Issue.record("expected malformed(line: \(line)) for \(fp(text))")
        } catch {
            #expect(error == .malformed(line: line), "\(fp(text))")
        }
    }
}
