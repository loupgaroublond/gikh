// W06.1: A→B of the corpus matches the golden Mode B byte for byte, in fmt form, with exactly
// the planned warnings. Plan: docs/w06-test-plan.md section 2. Fixtures: Tests/Fixtures/W06
// (corpus/<n>.swift in, corpus/<n>.gikh.expected in the notation; store/).

import Foundation
import Testing
import GikhCore

@Suite struct W06_1_Golden {

    /// The expected `warnings.map { $0.line(file: "<n>.swift") }` (plan sections 2 and 6).
    static let expectedWarnings: [String: [String]] = [
        "names": [],
        "syntax": [#"syntax.swift:33:5: warning: "DEBUG" is a compilation condition; it stays English"#],
        "senses": [
            #"senses.swift:11:5: warning: "open" has several senses (עפענען, אפן) and no dictionary entry chooses one; it stays English in "openDoors""#
        ],
        "missing": W06_5_Missing.expectedWarnings,
        "rewrites": [
            #"rewrites.swift:1:14: warning: "/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)"#,
            #"rewrites.swift:2:14: warning: "/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)"#,
            #"rewrites.swift:3:14: warning: bare regex literal written as #/…/# (Mode B has no bare regex literal)"#,
        ],
    ]

    // MARK: The corpus

    @Test(arguments: W06.corpus)
    func modeBIsTheGoldenFileByteForByte(name: String) throws {
        let r = try W06.aToB(name)
        W06.expectBytes(r.text, try W06.golden(name), "\(name): A→B text")
    }

    @Test(arguments: W06.corpus)
    func modeBIsInFmtForm(name: String) throws {
        let r = try W06.aToB(name)
        let formatted = try ModeBFormatter.format(r.text, spellings: try W06.spellings())
        W06.expectBytes(formatted.text, r.text, "\(name): fmt of A→B's text")
    }

    @Test(arguments: W06.corpus)
    func warningsAreExactlyThePlannedLines(name: String) throws {
        let r = try W06.aToB(name)
        W06.expectLines(
            W06.warningLines(r.warnings, file: "\(name).swift"), Self.expectedWarnings[name] ?? ["<no expectation>"],
            "\(name): warnings")
    }

    @Test(arguments: W06.corpus)
    func noProjectAdditionsAndOnlyMissingHasUntranslatedWords(name: String) throws {
        let r = try W06.aToB(name)
        #expect(r.projectAdditions.isEmpty, "\(name): \(r.projectAdditions.map { W06.fp($0) })")
        let expected = name == "missing" ? W06_5_Missing.expectedUntranslatedWords : []
        W06.expectLines(r.untranslatedWords, expected, "\(name): untranslatedWords")
    }

    // MARK: The criterion's named properties, on the golden files themselves

    @Test func capitalizedNameGetsGershayimAndHumpsGetMaqaf() throws {
        let names = try W06.golden("names")
        #expect(W06.contains(names, "״באניצער־זיצונג"), "names.gikh.expected has ״באניצער־זיצונג")
        #expect(W06.contains(names, "באזע64־קאדירט"), "names.gikh.expected has באזע64־קאדירט")
    }

    @Test(arguments: ["names", "syntax"])
    func everyWordOfEveryNameIsInFinalForms(name: String) throws {
        let lexed = try ModeBLexer(keywords: try W06.keywords()).lex(try W06.golden(name))
        let nameTokens = lexed.tokens.filter { $0.kind == .word && $0.keywordSpelling == nil }
        var words: [String] = []
        for token in nameTokens {
            // The word splitter of HebrewText.wordRanges, through its public user.
            words += LexiconCheck.yiddishWords(of: Signature(baseName: token.text, argumentLabels: nil))
        }
        #expect(!words.isEmpty, "\(name): no Yiddish words found in name tokens")
        for word in words {
            #expect(
                W06.sameBytes(Orthography.applyingFinalForms(word), word),
                "\(name): \(W06.fp(word)) is not in final forms")
        }
    }

    // MARK: The store

    @Test func storeModeBIsTheGoldenFileWithTwoProjectAdditions() throws {
        let r = try AToB.transpile(
            try W06.rawText("store/main.swift"), module: W06.storeModule, dictionaries: try W06.dictionaries(project: []))
        W06.expectBytes(r.text, try W06.modeB("store/main.gikh.expected"), "store: A→B text")
        W06.expectLines(W06.warningLines(r.warnings, file: "main.swift"), [], "store: warnings")

        let expected = try W06.storeAdditions()
        #expect(r.projectAdditions.count == expected.count, "store: \(r.projectAdditions.map { W06.fp($0) })")
        for (a, e) in zip(r.projectAdditions, expected) {
            W06.expectBytes(a.namespace.path, e.namespace.path, "store addition namespace")
            W06.expectBytes(a.english.text, e.english.text, "store addition english")
            W06.expectBytes(a.yiddish.text, e.yiddish.text, "store addition yiddish")
            #expect(a.dictionary == .project, "store addition: \(W06.fp(a))")
            #expect(a.location == nil, "store addition: \(W06.fp(a))")
        }
        W06.expectBytes(
            try ProjectDictionary.appending(r.projectAdditions, to: nil), try W06.rawText(W06.projectDictionaryFixture),
            "store: appending(projectAdditions, to: nil)")
    }

    @Test func storeEntriesAlreadyPresentAreNotAddedAgain() throws {
        let r = try AToB.transpile(
            try W06.rawText("store/main.swift"), module: W06.storeModule,
            dictionaries: try W06.dictionaries(project: try W06.storeEntries()))
        W06.expectBytes(r.text, try W06.modeB("store/main.gikh.expected"), "store with its entries: A→B text")
        #expect(r.projectAdditions.isEmpty, "store with its entries: \(r.projectAdditions.map { W06.fp($0) })")
    }
}
