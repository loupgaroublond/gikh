// W06.9: a translated compound name is written in official spelling, also where one of its words is
// a keyword's variant, and B→A reads such a word under both spellings (task 0101, D-0053; review
// evidence/W06/review-2.md R1, tampers T9 and T10).
//
// Fixtures: Tests/Fixtures/W06/compounds (own tables):
//  * table/: keywords struct, var, let, true, false, and open = אָפֿן with the variant אפן; one
//    ordinary row צאל → צאָל. The keyword and spelling tables are generated from it.
//  * lexicon/: the words (`--lexicon`): door = טיר, is = איז, open = אפן (unpointed: a variant of
//    the keyword open's word), count = צאל, half = האלב. It holds no keyword entry for open.
//  * dictionary 3 (in code): Shop.Door.ajar ↔ האלב־אפן, a compound with the same variant.
//  * mode-a/compounds.swift; mode-b/compounds.gikh.expected (A→B's output: every word official);
//    mode-b/handwritten.gikh (the same file as a person might write it, אפן unpointed in every
//    compound). Mode B in the W06 notation, markers placed by ModeBFormatter with no spellings.
//
// These tests pass today: they pin D-0053. Each of T9 (A→B writes the lexicon's spelling) and
// T10 (B→A drops the official lookup key, in the words, in the entries, or both) turns some red,
// and so does dropping the as-written key; see evidence/W06/0101-tests-report.md.

import Foundation
import Testing
import GikhCore

/// Helpers of the W06_9_ suite.
enum CP {
    static let root = "compounds"

    static let openWord = "\u{05D0}\u{05B8}\u{05E4}\u{05BF}\u{05DF}"
    static let openVariant = "\u{05D0}\u{05E4}\u{05DF}"
    static let countWord = "\u{05E6}\u{05D0}\u{05B8}\u{05DC}"
    static let countVariant = "\u{05E6}\u{05D0}\u{05DC}"
    static let half = "\u{05D4}\u{05D0}\u{05DC}\u{05D1}"
    static let maqaf = "\u{05BE}"

    static func load(_ directory: String) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W06.rawText("\(root)/\(directory)/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W06.rawText("\(root)/\(directory)/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W06.rawText("\(root)/\(directory)/candidates.yaml"), file: "candidates.yaml"))
    }

    static func table() throws -> Lexicon { try load("table") }
    static func words() throws -> Lexicon { try load("lexicon") }
    static func keywords() throws -> KeywordTable { try KeywordTable.generate(from: try table()).table }
    static func spellings() throws -> SpellingTable { SpellingTable.generate(from: try table()) }

    /// `ajar` ↔ `האלב־אפן` in Shop.Door: a dictionary-3 compound holding the keyword's variant.
    static func ajarEntry() throws -> DictionaryEntry {
        try W06.entry(.project, "Shop.Door", "ajar", half + maqaf + openVariant)
    }

    static func dictionaries(project: [DictionaryEntry]? = nil) throws -> ABDictionaries {
        let entries = try project ?? [ajarEntry()]
        return ABDictionaries(
            keywords: try keywords(), lexicon: try words(), bibliotek: [], project: entries,
            macrosAndSelectors: [], spellings: try spellings())
    }

    static func modeA() throws -> String { try W06.rawText("\(root)/mode-a/compounds.swift") }
    static func modeB(_ name: String) throws -> String { try W06.modeB("\(root)/mode-b/\(name)") }

    static func aToB(_ text: String, _ d: ABDictionaries) throws -> AToBResult {
        try AToB.transpile(text, module: "Shop", dictionaries: d)
    }

    static func bToA(_ text: String, _ d: ABDictionaries) throws -> BToAResult {
        try BToA.transpile(text, gikhPath: "c.gikh", module: "Shop", dictionaries: d, index: nil)
    }

    static func verify(_ text: String) throws -> [String] {
        let verifier = Verifier(keywords: try keywords(), spellings: try spellings(), fallbacks: try FallbackTable(entries: []))
        return verifier.verify(text, gikhPath: "c.gikh").map { "\($0.position.line):\($0.position.column) \($0.message)" }
    }

    static func openMessage() -> String {
        "\"\(openVariant)\" is a spelling variant of the keyword \"\(openWord)\" (open); write it as \"\(openWord)\" if the keyword is meant, or in backticks if it is a name"
    }
}

@Suite struct W06_9_Compounds {

    // MARK: The fixture

    @Test func theTablesHoldTheKeywordVariantAndAnOrdinaryVariant() throws {
        let rows = try CP.spellings().rows.map { W06.fp($0.variant) + "->" + W06.fp($0.official) }
        W06.expectLines(
            rows,
            [W06.fp(CP.openVariant) + "->" + W06.fp(CP.openWord), W06.fp(CP.countVariant) + "->" + W06.fp(CP.countWord)],
            "spelling rows")
        #expect(try CP.keywords().english(forYiddish: CP.openWord) == "open")
        #expect(try CP.words().entries(english: "open").map { W06.fp($0.yiddish) } == [W06.fp(CP.openVariant)])
        #expect(try CP.words().entries(english: "open").allSatisfy { !$0.keyword })
    }

    // MARK: A→B writes every word of a translated compound in official spelling

    @Test func aToBWritesTheCompoundsInOfficialSpelling() throws {
        let r = try CP.aToB(try CP.modeA(), try CP.dictionaries())
        W06.expectBytes(r.text, try CP.modeB("compounds.gikh.expected"), "A→B text")
        W06.expectLines(W06.warningLines(r.warnings, file: "compounds.swift"), [], "A→B warnings")
        #expect(r.projectAdditions.isEmpty, "\(r.projectAdditions.map { W06.fp($0) })")
        #expect(r.keywordVariants.isEmpty, "\(r.keywordVariants.map(\.message))")
    }

    /// Independent of the golden: no Yiddish word of any name in the output is a recorded variant.
    @Test func noWordOfAnyNameInTheOutputIsARecordedVariant() throws {
        let r = try CP.aToB(try CP.modeA(), try CP.dictionaries())
        let spellings = try CP.spellings()
        let tokens = try ModeBLexer(keywords: try CP.keywords()).lex(r.text).tokens
        var words: [String] = []
        for token in tokens where token.kind == .word && token.keywordSpelling == nil {
            words += LexiconCheck.yiddishWords(of: Signature(baseName: token.text, argumentLabels: nil))
        }
        #expect(words.count == 14, "\(words.count) words")
        let variants = words.filter { spellings.official(forVariant: $0) != nil }
        #expect(variants.isEmpty, "recorded variants written by A→B: \(variants.map { W06.fp($0) })")
    }

    @Test func theOutputPassesVerifyAndIsAFixedPointOfTheKeywordAwareFormatter() throws {
        let r = try CP.aToB(try CP.modeA(), try CP.dictionaries())
        W06.expectLines(try CP.verify(r.text), [], "verify of A→B's output")
        let f = try ModeBFormatter.format(r.text, spellings: try CP.spellings(), keywords: try CP.keywords())
        W06.expectBytes(f.text, r.text, "keyword-aware fmt of A→B's output")
        #expect(f.changes.isEmpty && f.keywordVariants.isEmpty, "\(f.changes.count) changes, \(f.keywordVariants.count) variants")
    }

    @Test func theCompoundsRoundTripByteForByte() throws {
        let d = try CP.dictionaries()
        let a = try CP.bToA(try CP.aToB(try CP.modeA(), d).text, d)
        W06.expectBytes(a.text, try CP.modeA(), "A→B→A")
        W06.expectLines(W06.warningLines(a.warnings, file: "c.gikh"), [], "B→A warnings")
        #expect(a.keywordVariants.isEmpty, "\(a.keywordVariants.map(\.message))")
    }

    // MARK: A dictionary-3 entry holding such a compound

    @Test func aDictionaryEntryCompoundIsWrittenInOfficialSpellingAndReadBack() throws {
        let d = try CP.dictionaries()
        let source = "struct Door {\n    var ajar = true\n}\n"
        let r = try CP.aToB(source, d)
        #expect(W06.contains(r.text, CP.half + CP.maqaf + CP.openWord), "האלב־אָפֿן in \(W06.fp(r.text))")
        #expect(!W06.contains(r.text, CP.half + CP.maqaf + CP.openVariant), "no האלב־אפן in \(W06.fp(r.text))")
        W06.expectLines(W06.warningLines(r.warnings, file: "d.swift"), [], "A→B warnings")
        #expect(r.projectAdditions.isEmpty, "\(r.projectAdditions.map { W06.fp($0) })")
        W06.expectLines(try CP.verify(r.text), [], "verify")
        let a = try CP.bToA(r.text, d)
        W06.expectBytes(a.text, source, "A→B→A")
        W06.expectLines(W06.warningLines(a.warnings, file: "c.gikh"), [], "B→A warnings")
    }

    @Test func withoutTheEntryTheSameCompoundReadsAsItsWords() throws {
        // Guard: the entry, not the words, gives `ajar` (so the entry's own lookup keys are tested).
        let r = try CP.aToB("struct Door {\n    var ajar = true\n}\n", try CP.dictionaries())
        let a = try CP.bToA(r.text, try CP.dictionaries(project: []))
        W06.expectBytes(a.text, "struct Door {\n    var halfOpen = true\n}\n", "B→A without the entry")
    }

    // MARK: B→A needs both lookup spellings

    /// The official key: A→B's own output (אָפֿן inside every compound, and in the entry's compound).
    @Test func bToAReadsTheOfficialSpellingInsideACompound() throws {
        let a = try CP.bToA(try CP.modeB("compounds.gikh.expected"), try CP.dictionaries())
        W06.expectBytes(a.text, try CP.modeA(), "B→A of the official spellings")
        W06.expectLines(W06.warningLines(a.warnings, file: "c.gikh"), [], "warnings")
    }

    /// The as-written key: a file a person wrote with אפן in every compound. fmt keeps and reports
    /// the keyword's variant there (D-0053, unchanged); B→A still reads it.
    @Test func bToAReadsTheVariantAsWrittenInsideACompound() throws {
        let input = try CP.modeB("handwritten.gikh")
        let a = try CP.bToA(input, try CP.dictionaries())
        W06.expectBytes(a.text, try CP.modeA(), "B→A of the variants as written")
        W06.expectLines(W06.warningLines(a.warnings, file: "c.gikh"), [], "warnings")
        let m = CP.openMessage()
        W06.expectLines(
            a.keywordVariants.map { "\($0.position.line):\($0.position.column) \($0.keyword) \($0.message)" },
            ["2:17", "3:18", "4:13", "8:11", "8:25"].map { "\($0) open \(m)" }, "keyword variants")
    }
}
