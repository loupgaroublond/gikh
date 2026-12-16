// Task 0183 (D-0139 point 1): the English-labelled twin. `ModelContainer`, `Schema` and
// `ModelConfiguration` have variadic initializers no wrapper can forward, so B→C writes the calls it
// recognises as calls of those types with ENGLISH labels (rule B, task 0140). For such a call to rank an
// initializer of the PROGRAM as the English does, Mode C writes, for every initializer declared directly
// in an `extension` (of anything: the rule does not look at what is extended) any of whose argument labels
// is a label of any variadic initializer entry, the declaration as it is (Yiddish labels) and, after its
// closing brace on the same line, `; ` and a twin with the entry labels in English that forwards to it.
//
// This suite pins the TEXT of the twin on the fixture manifest of task 0140 (Tests/Fixtures/T0140:
// `״קעסטל` = `Kit.Box`; entry labels `פאר` = for, `קאנפיגוראציעס` = configurations, `פלאן` = plan,
// `בלויז` = only; all placeholder words, as are the keywords added below).
//
// The locked T0163_1 checks are satisfied by `contains` on the declaration's line, which the twin's text
// satisfies too; so this suite asserts itself that the Yiddish-labelled declaration is STILL THERE (D-0126's
// rewriting of the declaration is gone) and that the twin FOLLOWS on the same line.
//
// The text pinned is the prototype's (evidence/W08/0183-prototype.diff), choices and all: the separator
// `; `, the one-line signature, the body `{ [try] [await] self.init(…) }`, the generated name
// `gikh_p<index>` for a parameter without a name. An implementation that writes another text of the same
// meaning changes these expectations through a lock change; the programs of T0183_3 do not care.

import Foundation
import Testing
import GikhCore

enum T0183 {
    /// The fixture keyword table of T0104 plus `inout`, `public` and `rethrows` (placeholder words).
    static func keywords() throws -> KeywordTable {
        let extra = [
            "  - {yiddish: איבערשרייב, english: override, keyword: true, note: placeholder}",
            "  - {yiddish: אריינארויס, english: inout, keyword: true, note: placeholder}",
            "  - {yiddish: עפנטלעך, english: public, keyword: true, note: placeholder}",
            "  - {yiddish: ווידערווארפט, english: rethrows, keyword: true, note: placeholder}",
        ].map { $0 + "\n" }.joined()
        var canonical = try W03.lexiconText("canonical.yaml")
        if !canonical.hasSuffix("\n") { canonical += "\n" }
        return try W03.build(try W03.lexicon(canonical: canonical + extra)).table
    }

    static func dictionaries(facts: TargetFacts = .empty, variadics: [DictionaryEntry]? = nil) throws -> ModeCDictionaries {
        var dictionaries = try T0140_VariadicInitializer.dictionaries(variadics: variadics)
        dictionaries.keywords = try keywords()
        dictionaries.targetFacts = facts
        return dictionaries
    }

    static func transpile(_ modeB: String, facts: TargetFacts = .empty, variadics: [DictionaryEntry]? = nil) throws -> ModeCFile {
        try BToC.transpile(modeB, gikhPath: T0104.gikhPath, dictionaries: try dictionaries(facts: facts, variadics: variadics))
    }

    /// Mode C's code lines are exactly `expected`, scalar for scalar (so: as many lines as Mode B has),
    /// and C→B gives the Mode B text back. Returns the file.
    @discardableResult static func expect(
        _ modeB: String, _ expected: [String], facts: TargetFacts = .empty, variadics: [DictionaryEntry]? = nil,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> ModeCFile {
        let file = try transpile(modeB, facts: facts, variadics: variadics)
        T0104.expectCodeLines(file, expected.map { $0 + "\n" }.joined(), sourceLocation: sourceLocation)
        #expect(
            T0104.lines(modeB).count == expected.count, "the expectation has not one line per Mode B line",
            sourceLocation: sourceLocation)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try keywords())
        expectScalars(
            try ModeBFormatter.format(back, spellings: .none).text, try ModeBFormatter.format(modeB, spellings: .none).text,
            "C→B of B→C", sourceLocation: sourceLocation)
        return file
    }

    /// `extension <type> {` / one line per member / `}`.
    static func ext(_ members: [String], of type: String = "אייגן") -> String {
        "פארלענגערונג \(type) {\n" + members.map { "    \($0)\n" }.joined() + "}\n"
    }

    static func extC(_ members: [String], of type: String = "אייגן") -> [String] {
        ["extension \(type) {"] + members.map { "    \($0)" } + ["}"]
    }

    /// The twins of a file: the source map's inserted `fallback` entries (no Mode B text).
    static func twins(_ file: ModeCFile) -> [String] {
        file.sourceMap.entries.filter { $0.kind == .fallback && $0.gikhText.isEmpty }.map(\.swiftText)
    }

    static func contains(_ text: String, _ part: String) -> Bool { T0163.contains(text, part) }

    static let errorText =
        "#error(\"gikh: this initializer has a variadic parameter and an argument label of a variadic initializer of the library; Gikh cannot write its English-labelled twin: give it another label or make it a static factory\")"
}

@Suite struct T0183_1_TwinText {

    // MARK: The declaration stays, the twin follows on its line

    @Test func theDeclarationKeepsItsYiddishLabelsAndTheTwinFollowsOnTheSameLine() throws {
        let source = T0183.ext(["אנהייב(פאר א: Int, קאנפיגוראציעס ב: Int) {}"], of: "״קעסטל")
        let file = try T0183.expect(
            source,
            T0183.extC(
                [
                    "init(פאר א: Int, קאנפיגוראציעס ב: Int) {}; init(for א: Int, configurations ב: Int) { self.init(פאר: א, קאנפיגוראציעס: ב) }"
                ], of: "״קעסטל"))
        // Said apart, because the locked T0163_1 accepts a line that merely CONTAINS the English signature.
        let line = T0104.codeLines(file.text)[1]
        #expect(
            scalars(line).starts(with: scalars("    init(פאר א: Int, קאנפיגוראציעס ב: Int) {}; init(for א: Int")),
            "the Yiddish-labelled declaration is not first on its line: \(fp(line))")
        #expect(T0183.twins(file) == ["init(for א: Int, configurations ב: Int) { self.init(פאר: א, קאנפיגוראציעס: ב) }"])
    }

    @Test func aSingleNameBecomesTheInternalNameOfTheTwinAndOtherLabelsAreUnchanged() throws {
        // `נאמען` is a label of no variadic entry: it stays, in the twin's signature and in the forwarding.
        try T0183.expect(
            T0183.ext(["אנהייב(פאר: Int, נאמען: Int) {}"], of: "״קעסטל"),
            T0183.extC(
                ["init(פאר: Int, נאמען: Int) {}; init(for פאר: Int, נאמען: Int) { self.init(פאר: פאר, נאמען: נאמען) }"],
                of: "״קעסטל"))
    }

    @Test func theRuleDoesNotLookAtWhatIsExtended() throws {
        let twin = "init(פאר א: Int) {}; init(for א: Int) { self.init(פאר: א) }"
        // A type of the program, another library type, a module-qualified one, generic and constrained
        // extensions, a protocol.
        for type in ["אייגן", "״פלאן", "״קיט.״קעסטל", "Optional", "Array וואו Element == Int", "אייגן.אינעווייניק"] {
            let english = type.replacingOccurrences(of: "וואו", with: "where")
            try T0183.expect(T0183.ext(["אנהייב(פאר א: Int) {}"], of: type), T0183.extC([twin], of: english))
        }
        // Nor at the target's facts: a name the target declares, and no facts at all.
        let facts = TargetFacts(declaredNames: ["״קעסטל", "אייגן"])
        try T0183.expect(T0183.ext(["אנהייב(פאר א: Int) {}"], of: "״קעסטל"), T0183.extC([twin], of: "״קעסטל"), facts: facts)
        try T0183.expect(T0183.ext(["אנהייב(פאר א: Int) {}"]), T0183.extC([twin]), facts: facts)
    }

    @Test func aLabelOfAnyEntryCountsAndEveryEntryLabelIsWrittenInEnglish() throws {
        // `פלאן` is a label of `init(for:plan:configurations:)` only, `בלויז` of `init(for:only:)` only: no
        // entry has both, and the initializer has a label (`טעם`) of none.
        try T0183.expect(
            T0183.ext(["אנהייב(פלאן א: Int) {}", "אנהייב(בלויז א: Int, פלאן ב: Int, טעם ג: Int) {}"]),
            T0183.extC([
                "init(פלאן א: Int) {}; init(plan א: Int) { self.init(פלאן: א) }",
                "init(בלויז א: Int, פלאן ב: Int, טעם ג: Int) {}; init(only א: Int, plan ב: Int, טעם ג: Int) { self.init(בלויז: א, פלאן: ב, טעם: ג) }",
            ]))
    }

    // MARK: What the twin carries

    @Test func attributesModifiersGenericsDefaultsAndTheWhereClauseAreCarried() throws {
        let source = T0183.ext([
            "@MainActor עפנטלעך אנהייב?<ט: Equatable>(פאר א: ט, בלויז: Int = 3) וואו ט: Sendable {",
            "    צוריק גארנישט",
            "}",
        ])
        try T0183.expect(
            source,
            T0183.extC([
                "@MainActor public init?<ט: Equatable>(פאר א: ט, בלויז: Int = 3) where ט: Sendable {",
                "    return nil",
                "}; @MainActor public init?<ט: Equatable>(for א: ט, only בלויז: Int = 3) where ט: Sendable { self.init(פאר: א, בלויז: בלויז) }",
            ]))
    }

    @Test func aThrowingInitializerIsForwardedWithTry() throws {
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: Int) ווארפט {}"]),
            T0183.extC(["init(פאר א: Int) throws {}; init(for א: Int) throws { try self.init(פאר: א) }"]))
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: () ווארפט -> Int) ווידערווארפט {}"]),
            T0183.extC([
                "init(פאר א: () throws -> Int) rethrows {}; init(for א: () throws -> Int) rethrows { try self.init(פאר: א) }"
            ]))
    }

    @Test func anAsyncInitializerIsForwardedWithAwait() throws {
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: Int) אסינכראן {}"]),
            T0183.extC(["init(פאר א: Int) async {}; init(for א: Int) async { await self.init(פאר: א) }"]))
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: Int) אסינכראן ווארפט {}"]),
            T0183.extC([
                "init(פאר א: Int) async throws {}; init(for א: Int) async throws { try await self.init(פאר: א) }"
            ]))
    }

    @Test func anInoutParameterIsForwardedWithAnAmpersand() throws {
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: אריינארויס Int, נאמען ב: אריינארויס Int) {}"]),
            T0183.extC([
                "init(פאר א: inout Int, נאמען ב: inout Int) {}; init(for א: inout Int, נאמען ב: inout Int) { self.init(פאר: &א, נאמען: &ב) }"
            ]))
    }

    @Test func anAutoclosureParameterIsForwardedAsACall() throws {
        try T0183.expect(
            T0183.ext([
                "אנהייב(פאר א: @autoclosure () -> Int) {}",
                "אנהייב(פלאן א: @autoclosure () ווארפט -> Int) ווידערווארפט {}",
                "אנהייב(בלויז א: @autoclosure () אסינכראן ווארפט -> Int) אסינכראן ווארפט {}",
                "אנהייב(קאנפיגוראציעס א: @escaping () -> Int = { 1 }) {}",
            ]),
            T0183.extC([
                "init(פאר א: @autoclosure () -> Int) {}; init(for א: @autoclosure () -> Int) { self.init(פאר: א()) }",
                "init(פלאן א: @autoclosure () throws -> Int) rethrows {}; init(plan א: @autoclosure () throws -> Int) rethrows { try self.init(פלאן: try א()) }",
                "init(בלויז א: @autoclosure () async throws -> Int) async throws {}; init(only א: @autoclosure () async throws -> Int) async throws { try await self.init(בלויז: try await א()) }",
                // `@escaping` is no autoclosure: the closure itself is passed on.
                "init(קאנפיגוראציעס א: @escaping () -> Int = { 1 }) {}; init(configurations א: @escaping () -> Int = { 1 }) { self.init(קאנפיגוראציעס: א) }",
            ]))
    }

    @Test func unlabelledAndUnnamedParametersAreForwarded() throws {
        try T0183.expect(
            T0183.ext(["אנהייב(פאר א: Int, _ ב: Int, טעם _: Int, _: Int) {}"]),
            T0183.extC([
                "init(פאר א: Int, _ ב: Int, טעם _: Int, _: Int) {}; init(for א: Int, _ ב: Int, טעם gikh_p2: Int, _ gikh_p3: Int) { self.init(פאר: א, ב, טעם: gikh_p2, gikh_p3) }"
            ]))
    }

    @Test func everythingAtOnce() throws {
        let source = T0183.ext([
            "@MainActor עפנטלעך אנהייב?<ט: Equatable>(פאר א: אריינארויס ט, _ ב: @autoclosure () ווארפט -> Int, בלויז: Int = 3, טעם _: Int, _: Int) אסינכראן ווארפט וואו ט: Sendable {",
            "    צוריק גארנישט",
            "}",
        ])
        try T0183.expect(
            source,
            T0183.extC([
                "@MainActor public init?<ט: Equatable>(פאר א: inout ט, _ ב: @autoclosure () throws -> Int, בלויז: Int = 3, טעם _: Int, _: Int) async throws where ט: Sendable {",
                "    return nil",
                "}; @MainActor public init?<ט: Equatable>(for א: inout ט, _ ב: @autoclosure () throws -> Int, only בלויז: Int = 3, טעם gikh_p3: Int, _ gikh_p4: Int) async throws where ט: Sendable { try await self.init(פאר: &א, try ב(), בלויז: בלויז, טעם: gikh_p3, gikh_p4) }",
            ]))
    }

    // MARK: Lines

    @Test func aSignatureOverSeveralLinesGivesATwinOnOneLineAfterTheClosingBrace() throws {
        let source = T0183.ext([
            "אנהייב(", "    פאר א: Int, // הערה", "    פלאן ב: Int", ") {", "    דרוק(א)", "}", "פונקציע ז() {}",
        ])
        let file = try T0183.expect(
            source,
            T0183.extC([
                "init(", "    פאר א: Int, // הערה", "    פלאן ב: Int", ") {", "    דרוק(א)",
                "}; init( for א: Int, plan ב: Int ) { self.init(פאר: א, פלאן: ב) }", "func ז() {}",
            ]))
        // No line is added: the text is the `#sourceLocation` line and one line per Mode B line.
        #expect(T0104.lines(file.text).count == T0104.lines(source).count + 1)
    }

    @Test func aDeclarationOnOneLineWithItsExtension() throws {
        try T0183.expect(
            "פארלענגערונג אייגן { אנהייב(פאר א: Int) {} }\nלאז ג = 1\n",
            ["extension אייגן { init(פאר א: Int) {}; init(for א: Int) { self.init(פאר: א) } }", "let ג = 1"])
    }

    @Test func anInitializerInsideIfConfigInAnExtensionHasATwin() throws {
        try T0183.expect(
            T0183.ext(["#אויב DEBUG", "אנהייב(פאר א: Int) {}", "#סוף"]),
            T0183.extC(["#if DEBUG", "init(פאר א: Int) {}; init(for א: Int) { self.init(פאר: א) }", "#endif"]))
    }

    // MARK: No twin

    @Test func noTwinForAnInitializerInATypesBody() throws {
        for keyword in ["סטרוקטור", "קלאס", "רשימה"] {
            let english = ["סטרוקטור": "struct", "קלאס": "class", "רשימה": "enum"][keyword] ?? ""
            let file = try T0183.expect(
                "\(keyword) אייגן {\n    אנהייב(פאר א: Int) {}\n}\n", ["\(english) אייגן {", "    init(פאר א: Int) {}", "}"])
            #expect(T0183.twins(file).isEmpty && file.fallbacks.isEmpty)
        }
        // A requirement of a protocol has no body.
        try T0183.expect("פראטאקאל פ {\n    אנהייב(פאר א: Int)\n}\n", ["protocol פ {", "    init(פאר א: Int)", "}"])
        // A type nested in an extension: its body is a type's body.
        try T0183.expect(
            T0183.ext(["סטרוקטור אינעווייניק {", "    אנהייב(פאר א: Int) {}", "}"]),
            T0183.extC(["struct אינעווייניק {", "    init(פאר א: Int) {}", "}"]))
    }

    @Test func noTwinWithoutALabelOfAnEntry() throws {
        let file = try T0183.expect(
            T0183.ext(["אנהייב(נאמען א: Int, טעם ב: Int) {}", "אנהייב(_ פאר: Int) {}", "אנהייב() {}"], of: "״קעסטל"),
            T0183.extC(["init(נאמען א: Int, טעם ב: Int) {}", "init(_ פאר: Int) {}", "init() {}"], of: "״קעסטל"))
        #expect(T0183.twins(file).isEmpty && file.fallbacks.isEmpty)
        // A function is no initializer, whatever its labels.
        try T0183.expect(T0183.ext(["פונקציע מאך(פאר א: Int) {}"]), T0183.extC(["func מאך(פאר א: Int) {}"]))
    }

    @Test func noTwinWhenTheEnglishLabelsEqualTheYiddishOnes() throws {
        // An entry whose label `only` has no Yiddish word (a table made for this test).
        let variadics = [try plainEntry(.bibliotek, "Kit.Box", "init(for:only:)", "(פאר:only:)")]
        let file = try T0183.expect(
            T0183.ext(["אנהייב(only א: Int) {}", "אנהייב(פאר א: Int, only ב: Int) {}"]),
            T0183.extC([
                "init(only א: Int) {}",
                "init(פאר א: Int, only ב: Int) {}; init(for א: Int, only ב: Int) { self.init(פאר: א, only: ב) }",
            ]), variadics: variadics)
        #expect(T0183.twins(file).count == 1)
    }

    @Test func noTwinWithoutVariadicInitializerEntries() throws {
        // `log(_:)` is a variadic entry, but of a function.
        let variadics = [try plainEntry(.bibliotek, "Kit", "log(_:)", "לאג(_:)")]
        let file = try T0183.expect(
            T0183.ext(["אנהייב(פאר א: Int) {}"], of: "״קעסטל"), T0183.extC(["init(פאר א: Int) {}"], of: "״קעסטל"),
            variadics: variadics)
        #expect(T0183.twins(file).isEmpty)
    }

    // MARK: An own variadic parameter

    @Test func anOwnVariadicParameterGivesAnErrorDirectiveInTheTwinsPlace() throws {
        let source = T0183.ext(["אנהייב(נאמען א: Int) {}", "אנהייב(פאר א: Int..., טעם ב: Int = 0) {", "}", "אנהייב(פלאן א: Int) {}"])
        let file = try T0183.expect(
            source,
            T0183.extC([
                "init(נאמען א: Int) {}", "init(פאר א: Int..., טעם ב: Int = 0) {", "}; " + T0183.errorText,
                "init(פלאן א: Int) {}; init(plan א: Int) { self.init(פלאן: א) }",
            ]))
        // Line: the declaration's closing brace is on line 4 of Mode B, so on line 5 of Mode C (one
        // `#sourceLocation` line before), and the compiler reports the directive at the `.gikh` line 4.
        let lines = T0104.lines(file.text)
        #expect(lines.indices.filter { T0183.contains(lines[$0], "#error(") } == [4], "\(lines.map { fp($0) })")
        // What the message has to say.
        #expect(T0183.contains(lines[4], "#error(\"gikh: "))
        #expect(T0183.contains(lines[4], "give it another label or make it a static factory"))
        #expect(T0183.twins(file).count == 2)
    }

    @Test func aVariadicParameterWithoutAnEntryLabelIsLeftAlone() throws {
        let file = try T0183.expect(
            T0183.ext(["אנהייב(נאמען א: Int...) {}"]), T0183.extC(["init(נאמען א: Int...) {}"]))
        #expect(T0183.twins(file).isEmpty)
    }

    // MARK: The source map and the fallback uses

    @Test func theTwinIsOneInsertedFallbackEntryAndOneFallbackUseOfClassVariadic() throws {
        let source = T0183.ext(["אנהייב(פאר א: Int) {}", "אנהייב(נאמען א: Int) {}", "אנהייב(פלאן א: Int...) {}"])
        let file = try T0183.transpile(source)
        let twin = "init(for א: Int) { self.init(פאר: א) }"
        #expect(T0183.twins(file) == [twin, T0183.errorText])
        // The use: at the Mode B position after the declaration's `}`, the whole twin as the English, no Yiddish.
        #expect(
            file.fallbacks.map { "\($0.line):\($0.column) \($0.fallbackClass) \($0.task) \(fp($0.english)) \(fp($0.yiddish))" }
                == [
                    "2:26 variadic 0095 \(fp(twin)) \(fp(""))",
                    "4:30 variadic 0095 \(fp(T0183.errorText)) \(fp(""))",
                ], "\(file.fallbacks)")
        // In Mode C it stands after `; `, one line further (`#sourceLocation`); columns in UTF-8.
        let entries = file.sourceMap.entries.filter { $0.kind == .fallback }
        #expect(entries.map { "\($0.swiftLine):\($0.swiftColumn) \($0.gikhLine):\($0.gikhColumn)" } == ["3:30 2:26", "5:35 4:30"])
    }

    @Test func cToBRemovesTheTwinAndItsSeparator() throws {
        let source = T0183.ext(["אנהייב(פאר א: Int) {}", "אנהייב(פלאן א: Int...) {}"], of: "״קעסטל") + "לאז ג = ״קעסטל(פאר: 1)\n"
        let file = try T0183.transpile(source)
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try T0183.keywords())
        #expect(!T0183.contains(back, "self.init") && !T0183.contains(back, "#error") && !T0183.contains(back, ";"), "\(fp(back))")
        #expect(!T0183.contains(back, "for") && !T0183.contains(back, "plan"), "\(fp(back))")
        expectScalars(
            try ModeBFormatter.format(back, spellings: .none).text, try ModeBFormatter.format(source, spellings: .none).text,
            "C→B of B→C")
        // And B→C of that is the same Mode C again.
        let again = try T0183.transpile(back)
        expectScalars(again.text, file.text, "B→C of C→B of B→C")
    }
}
