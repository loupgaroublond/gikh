// Task 0183 (D-0139 points 2 and 5): the call forms of rule B, and what is gone.
//
// Rule B (task 0140, D-0131 item 1) writes the labels of a call in English when the callee NAMES one of the
// library types with a variadic initializer entry and the labels are all labels of one entry. D-0139 adds two
// forms that name the type: `T.self.init(…)` and `(T)(…)` (probes q01 and q03: silent at c5959250, where the
// call kept its Yiddish labels and could not reach an own initializer written in English). The forms rule B
// had are pinned again here, because the same decision removes their neighbours: the label rewriting of own
// initializers (D-0126/D-0131), the refusal of an implicit `.init` and its label
// `gikh_writeTheTypeNameBeforeInit_task0163`.
//
// On the fixture manifest of task 0140 (`״קעסטל` = `Kit.Box`, module `״קיט`; placeholder words). Convert-only;
// the programs that run are in T0183_3. Helpers: `T0183` (T0183_1_TwinText).

import Foundation
import Testing
import GikhCore

@Suite struct T0183_2_CallForms {

    /// The last code line of Mode C is `english`, with `rows` fallback uses (one per English label), all of
    /// class `variadic`; C→B gives the Mode B text back unless `roundTrip` is false.
    static func expectLast(
        _ modeB: String, _ english: String, rows: Int, facts: TargetFacts = .empty, roundTrip: Bool = true,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let file = try T0183.transpile(modeB, facts: facts)
        expectScalars(T0104.codeLines(file.text).last ?? "", english, "the call", sourceLocation: sourceLocation)
        let uses = file.fallbacks.filter { !$0.yiddish.isEmpty }
        #expect(uses.count == rows, "\(uses)", sourceLocation: sourceLocation)
        #expect(uses.allSatisfy { $0.fallbackClass == "variadic" && $0.task == "0095" }, "\(uses)", sourceLocation: sourceLocation)
        if roundTrip {
            let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try T0183.keywords())
            expectScalars(
                try ModeBFormatter.format(back, spellings: .none).text, try ModeBFormatter.format(modeB, spellings: .none).text,
                "C→B of B→C", sourceLocation: sourceLocation)
        }
    }

    // MARK: The two new forms (red at c5959250)

    @Test func theTypeDotSelfDotInit() throws {
        try Self.expectLast(
            "לאז א = ״קעסטל.זיך.אנהייב(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = ״קעסטל.self.init(for: 1, configurations: 2)", rows: 2)
        // One label of the entry is a call of it too, as for the bare call.
        try Self.expectLast("לאז א = ״קעסטל.זיך.אנהייב(פאר: 1)\n", "let א = ״קעסטל.self.init(for: 1)", rows: 1)
        // Module-qualified, and through the umbrella module.
        try Self.expectLast("לאז א = ״קיט.״קעסטל.זיך.אנהייב(פאר: 1)\n", "let א = ״קיט.״קעסטל.self.init(for: 1)", rows: 1)
        try Self.expectLast(
            "לאז א = ביבליאטעק.״קעסטל.זיך.אנהייב(פאר: 1)\n", "let א = ביבליאטעק.״קעסטל.self.init(for: 1)", rows: 1)
        // The reference by its labels.
        try Self.expectLast(
            "לאז א = ״קעסטל.זיך.אנהייב(פאר:קאנפיגוראציעס:)\n", "let א = ״קעסטל.self.init(for:configurations:)", rows: 2)
    }

    @Test func theTypeInParentheses() throws {
        try Self.expectLast(
            "לאז א = (״קעסטל)(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = (״קעסטל)(for: 1, configurations: 2)", rows: 2)
        try Self.expectLast("לאז א = ((״קעסטל))(פאר: 1)\n", "let א = ((״קעסטל))(for: 1)", rows: 1)
        try Self.expectLast("לאז א = (״קיט.״קעסטל)(פאר: 1)\n", "let א = (״קיט.״קעסטל)(for: 1)", rows: 1)
        try Self.expectLast("לאז א = (״קעסטל).אנהייב(פאר: 1)\n", "let א = (״קעסטל).init(for: 1)", rows: 1)
        try Self.expectLast("לאז א = (״קעסטל).אנהייב(פאר:בלויז:)\n", "let א = (״קעסטל).init(for:only:)", rows: 2)
        // Both at once.
        try Self.expectLast("לאז א = (״קיט.״קעסטל).זיך.אנהייב(פאר: 1)\n", "let א = (״קיט.״קעסטל).self.init(for: 1)", rows: 1)
    }

    @Test func theNewFormsOnWhatDoesNotNameTheLibraryTypeAreLeftAlone() throws {
        // A tuple of two, a labelled element, a type of the program, a name the target declares, a label of no
        // entry, another member after `.self`.
        try Self.expectLast("לאז א = (״קעסטל, 1)\n", "let א = (״קעסטל, 1)", rows: 0)
        try Self.expectLast("לאז א = (א: ״קעסטל)(פאר: 1)\n", "let א = (א: ״קעסטל)(פאר: 1)", rows: 0)
        try Self.expectLast("לאז א = אייגן.זיך.אנהייב(פאר: 1)\n", "let א = אייגן.self.init(פאר: 1)", rows: 0)
        try Self.expectLast("לאז א = (אייגן)(פאר: 1)\n", "let א = (אייגן)(פאר: 1)", rows: 0)
        let facts = TargetFacts(declaredNames: ["״קעסטל"])
        try Self.expectLast("לאז א = ״קעסטל.זיך.אנהייב(פאר: 1)\n", "let א = ״קעסטל.self.init(פאר: 1)", rows: 0, facts: facts)
        try Self.expectLast("לאז א = (״קעסטל)(פאר: 1)\n", "let א = (״קעסטל)(פאר: 1)", rows: 0, facts: facts)
        try Self.expectLast("לאז א = ״קעסטל.זיך.אנהייב(פאר: 1, טעם: 2)\n", "let א = ״קעסטל.self.init(פאר: 1, טעם: 2)", rows: 0)
        try Self.expectLast("לאז א = (״קעסטל)(טעם: 2)\n", "let א = (״קעסטל)(טעם: 2)", rows: 0)
        try Self.expectLast("לאז א = ״קעסטל.זיך.מאך(פאר: 1)\n", "let א = ״קעסטל.self.מאך(פאר: 1)", rows: 0)
        try Self.expectLast("לאז א = ״קעסטל.זיך\n", "let א = ״קעסטל.self", rows: 0)
        // A metatype VALUE is not the type's name (the documented limit of T0183_4).
        try Self.expectLast("לאז ב = ״קעסטל.זיך\nלאז א = ב.אנהייב(פאר: 1)\n", "let א = ב.init(פאר: 1)", rows: 0)
    }

    // MARK: The forms rule B had (green at c5959250; kept)

    @Test func theFormsRuleBHadAreKept() throws {
        try Self.expectLast("לאז א = ״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = ״קעסטל(for: 1, configurations: 2)", rows: 2)
        try Self.expectLast(
            "לאז א = ״קעסטל.אנהייב(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = ״קעסטל.init(for: 1, configurations: 2)", rows: 2)
        try Self.expectLast(
            "לאז א = ״קיט.״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = ״קיט.״קעסטל(for: 1, configurations: 2)", rows: 2)
        try Self.expectLast(
            "לאז א = ביבליאטעק.״קעסטל(פאר: 1, קאנפיגוראציעס: 2)\n", "let א = ביבליאטעק.״קעסטל(for: 1, configurations: 2)", rows: 2)
        try Self.expectLast(
            "לאז א = ״קיט.״קעסטל.אנהייב(פאר: 1, בלויז: 2)\n", "let א = ״קיט.״קעסטל.init(for: 1, only: 2)", rows: 2)
        try Self.expectLast(
            "לאז א = ״קעסטל.אנהייב(פאר:קאנפיגוראציעס:)\n", "let א = ״קעסטל.init(for:configurations:)", rows: 2)
    }

    @Test func selfInAnExtensionOfTheTypeIsKept() throws {
        // From an initializer without an entry label (so the extension has no twin and the call is the last
        // fallback use of the file).
        func ext(_ call: String) -> String {
            "פארלענגערונג ״קעסטל {\n    אנהייב(נאמען א: Int, טעם ב: Int) {\n        \(call)\n    }\n}\n"
        }
        func expectCall(_ call: String, _ english: String, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
            let file = try T0183.transpile(ext(call))
            expectScalars(T0104.codeLines(file.text)[2], "        " + english, "the call", sourceLocation: sourceLocation)
            #expect(file.fallbacks.count == 2, "\(file.fallbacks)", sourceLocation: sourceLocation)
        }
        try expectCall("זיך.אנהייב(פאר: 1, קאנפיגוראציעס: 2)", "self.init(for: 1, configurations: 2)")
        // (`Self` has no word in the fixture lexicon and is written bare.)
        try expectCall("זיך = Self(פאר: 1, קאנפיגוראציעס: 2)", "self = Self(for: 1, configurations: 2)")
        try expectCall("זיך = Self.אנהייב(פאר: 1, קאנפיגוראציעס: 2)", "self = Self.init(for: 1, configurations: 2)")
        // In an extension of a type of the program `self.init` is the program's.
        let own = try T0183.transpile(
            "פארלענגערונג אייגן {\n    אנהייב(נאמען א: Int) {\n        זיך.אנהייב(פאר: 1, קאנפיגוראציעס: 2)\n    }\n}\n")
        expectScalars(T0104.codeLines(own.text)[2], "        self.init(פאר: 1, קאנפיגוראציעס: 2)", "the call")
        #expect(own.fallbacks.isEmpty, "\(own.fallbacks)")
    }

    // MARK: What is gone (red at c5959250)

    /// D-0131 item 2 refused an implicit `.init(l1: …)` when the program had an initializer with the labels of
    /// an entry: the first label became `gikh_writeTheTypeNameBeforeInit_task0163`. Now it is left alone,
    /// whatever the program declares, in the file or by the target's facts.
    @Test func anImplicitInitIsLeftAloneWhateverTheProgramDeclares() throws {
        let call = "לאז א: ״קעסטל = .אנהייב(פאר: 1, קאנפיגוראציעס: 2)\n"
        let english = "let א: ״קעסטל = .init(פאר: 1, קאנפיגוראציעס: 2)"
        // An initializer of the labels in an extension of the library type, in a type's body, and in another
        // file of the target.
        let inExtension = T0183.ext(["אנהייב(פאר א: Int, קאנפיגוראציעס ב: Int) {}"], of: "״קעסטל")
        let inBody = "סטרוקטור אייגן {\n    אנהייב(פאר א: Int, קאנפיגוראציעס ב: Int) {}\n}\n"
        let facts = TargetFacts(ownMembers: [TargetFacts.OwnMember(kind: "init", signature: "(פאר:קאנפיגוראציעס:)")])
        for (source, own) in [(inExtension + call, TargetFacts.empty), (inBody + call, .empty), (call, facts), (call, .empty)] {
            let file = try T0183.transpile(source, facts: own)
            expectScalars(T0104.codeLines(file.text).last ?? "", english, "the implicit .init")
            #expect(!T0183.contains(file.text, "gikh_"), "\(fp(file.text))")
            #expect(file.fallbacks.allSatisfy { $0.yiddish.isEmpty }, "\(file.fallbacks)")
        }
    }

    /// D-0126 wrote the English labels INTO the declaration. Now the declaration keeps its labels, the twin
    /// stands beside it, and the call that names the type is in English as before.
    @Test func theOwnInitializerIsNotRewrittenAndItsCallIsInEnglish() throws {
        let source = T0163.ownSource()
        let lines = T0104.codeLines(try T0183.transpile(source).text)
        expectScalars(
            lines[1],
            "    init(פאר א: Int, קאנפיגוראציעס ב: Int) {}; init(for א: Int, configurations ב: Int) { self.init(פאר: א, קאנפיגוראציעס: ב) }",
            "the declaration and its twin")
        expectScalars(lines[3], "let ג = ״קעסטל(for: 1, configurations: 2)", "the call")
        // On a type of the program every form keeps the Yiddish labels and finds the declaration as written.
        let own = T0183.ext(["אנהייב(פאר א: Int) {}"])
            + "לאז א = אייגן(פאר: 1)\nלאז ב = אייגן.אנהייב(פאר: 1)\nלאז ג: אייגן = .אנהייב(פאר: 1)\nלאז ד = אייגן.זיך.אנהייב(פאר: 1)\n"
        let file = try T0183.transpile(own)
        #expect(
            T0104.codeLines(file.text).suffix(4).map { fp($0) } == [
                "let א = אייגן(פאר: 1)", "let ב = אייגן.init(פאר: 1)", "let ג: אייגן = .init(פאר: 1)", "let ד = אייגן.self.init(פאר: 1)",
            ].map { fp($0) })
        #expect(file.fallbacks.count == 1, "only the twin: \(file.fallbacks)")
    }
}
