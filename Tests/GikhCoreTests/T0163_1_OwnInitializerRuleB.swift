// Task 0163, finding F1 of evidence/W08/0138-0141-review.md: rule B of task 0140 (`״T(l1: …)` gets English
// labels when they are labels of a variadic entry of T's initializer) ignored initializers the PROGRAM declares
// in an extension of the library type. Such an initializer kept its Yiddish labels, so the rewritten call no
// longer named it and reached an original of the framework: a silent change of meaning.
//
// Pinned here on the fixture manifest of task 0140 (Tests/Fixtures/T0140; `״קעסטל` has variadic entries):
// - the call and the program's own initializer are written with the SAME labels in Mode C, either both
//   Yiddish (the rule does not fire) or both English (the declaration is rewritten with the call); the two
//   Mode C texts accepted are spelled out. Fails at fc71840f;
// - C→B gives the Mode B text back either way;
// - controls that pass at fc71840f and kill mutations M7 and M14's neighbours of the review: without an own
//   initializer the rule fires; D-0115 choice 4 (a callee name the target declares is the program's).
// The class and task of a rewritten label in the fallback report are pinned in T0163_2 (through the tool).

import Testing
import GikhCore

enum T0163 {
    /// A Mode B file: an extension of the library type `״קעסטל` with one initializer, then one call.
    /// `פארלענגערונג` and `אנהייב` are the fixture keyword table's `extension` and `init` (placeholders).
    static func ownSource(
        parameters: String = "פאר א: Int, קאנפיגוראציעס ב: Int", call: String = "״קעסטל(פאר: 1, קאנפיגוראציעס: 2)"
    ) -> String {
        """
        פארלענגערונג ״קעסטל {
            אנהייב(\(parameters)) {}
        }
        לאז ג = \(call)

        """
    }

    /// True if `line` contains `part`, compared by Unicode scalars.
    static func contains(_ line: String, _ part: String) -> Bool {
        let haystack = Array(line.unicodeScalars)
        let needle = Array(part.unicodeScalars)
        guard haystack.count >= needle.count else { return false }
        return (0...(haystack.count - needle.count)).contains { Array(haystack[$0..<($0 + needle.count)]) == needle }
    }
}

@Suite struct T0163_1_OwnInitializerRuleB {

    static func dictionaries(facts: TargetFacts = .empty) throws -> ModeCDictionaries {
        var dictionaries = try T0140_VariadicInitializer.dictionaries()
        dictionaries.targetFacts = facts
        return dictionaries
    }

    static func modeC(_ modeB: String, facts: TargetFacts = .empty) throws -> [String] {
        T0104.codeLines(try T0104.transpile(modeB, dictionaries: try dictionaries(facts: facts)).text)
    }

    // MARK: Fails at the head

    @Test func theCallAndTheOwnInitializerOfTheSameFileKeepTheSameLabels() throws {
        let source = T0163.ownSource()
        let lines = try Self.modeC(source)
        let declaration = lines.first { T0163.contains($0, "init(") } ?? ""
        let call = lines.last ?? ""
        let bothYiddish = T0163.contains(declaration, "init(פאר א: Int, קאנפיגוראציעס ב: Int)")
            && T0163.contains(call, "״קעסטל(פאר: 1, קאנפיגוראציעס: 2)")
        let bothEnglish = T0163.contains(declaration, "init(for א: Int, configurations ב: Int)")
            && T0163.contains(call, "״קעסטל(for: 1, configurations: 2)")
        #expect(bothYiddish || bothEnglish, "the call no longer names the program's initializer: \(lines.map { fp($0) })")
    }

    @Test func aSingleNameParameterKeepsItsNameAsTheInternalOne() throws {
        // `init(פאר: Int)` has no second name: if the label becomes English the Yiddish word stays as the
        // internal name (as the override rule does, D-0085), so the body still compiles.
        let source = T0163.ownSource(parameters: "פאר: Int, קאנפיגוראציעס: Int")
        let lines = try Self.modeC(source)
        let declaration = lines.first { T0163.contains($0, "init(") } ?? ""
        let call = lines.last ?? ""
        let bothYiddish = T0163.contains(declaration, "init(פאר: Int, קאנפיגוראציעס: Int)")
            && T0163.contains(call, "״קעסטל(פאר: 1, קאנפיגוראציעס: 2)")
        let bothEnglish = T0163.contains(declaration, "init(for פאר: Int, configurations קאנפיגוראציעס: Int)")
            && T0163.contains(call, "״קעסטל(for: 1, configurations: 2)")
        #expect(bothYiddish || bothEnglish, "\(lines.map { fp($0) })")
    }

    // MARK: Pass at the head and must keep passing

    @Test func cToBGivesBackTheModeBText() throws {
        try T0104.expectRoundTrip(T0163.ownSource(), dictionaries: try Self.dictionaries())
        try T0104.expectRoundTrip(
            T0163.ownSource(parameters: "פאר: Int, קאנפיגוראציעס: Int"), dictionaries: try Self.dictionaries())
    }

    @Test func withoutAnOwnInitializerTheRuleFires() throws {
        let lines = try Self.modeC("לאז ג = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n")
        #expect(T0163.contains(lines.last ?? "", "״קעסטל(for: 1, configurations: 2)"), "\(lines.map { fp($0) })")
    }

    @Test func anOwnInitializerWithALabelTheEntryLacksChangesNothing() throws {
        // `(פאר:נאמען:)`: `נאמען` is a label of no variadic entry. The declaration and its call stay Yiddish;
        // the other call is the framework's and is written in English, as before.
        let source = T0163.ownSource(parameters: "פאר א: Int, נאמען ב: Int", call: "״קעסטל(פאר: 1, נאמען: 2)")
            + "לאז ד = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n"
        let lines = try Self.modeC(source)
        #expect(lines.contains { T0163.contains($0, "init(פאר א: Int, נאמען ב: Int)") }, "\(lines.map { fp($0) })")
        #expect(lines.contains { T0163.contains($0, "״קעסטל(פאר: 1, נאמען: 2)") })
        #expect(T0163.contains(lines.last ?? "", "״קעסטל(for: 1, configurations: 2)"))
    }

    /// D-0115 choice 4 (mutation M7 of the review survived the suite): a callee name the target declares is the
    /// program's, and the call is left alone.
    @Test func aCalleeNameTheTargetDeclaresIsTheProgramsOwn() throws {
        let facts = TargetFacts(declaredNames: ["״קעסטל"])
        let file = try T0104.transpile(
            "לאז ג = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n", dictionaries: try Self.dictionaries(facts: facts))
        #expect(T0104.fallbackRows(file).isEmpty, "\(T0104.fallbackRows(file))")
        #expect(T0163.contains(T0104.codeLines(file.text).last ?? "", "״קעסטל(פאר: 1, קאנפיגוראציעס: 2)"))
        // The same call without that fact is rewritten: the assertion above is not vacuous.
        let plain = try T0104.transpile("לאז ג = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n", dictionaries: try Self.dictionaries())
        #expect(T0104.fallbackRows(plain).count == 2)
    }
}
