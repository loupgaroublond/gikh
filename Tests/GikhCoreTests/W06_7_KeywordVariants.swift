// W06.7: A↔B never makes or reads a keyword through a spelling change (task 0089, D-0051 items
// 1–5; review evidence/W06/review.md F1, F4, tamper T8).
//
// Fixtures: Tests/Fixtures/W06/keyword-variants (its own tables; the W06 fixture lexicon is not used):
//  * table/: stands in for the compiled tables. Keyword table and spelling table are generated from
//    it, as the command line's come from the real lexicon. Its spelling table holds three keyword
//    variants (שאפן → init's שאַפֿן, פאלש → false's פֿאַלש, גארנישט → nil's גאָרנישט) and two ordinary
//    ones (צאל → צאָל, װערט → ווערט).
//  * lexicon/: what `--lexicon` gives (the words). The same keyword entries, no variants, and name
//    words written without points: create = שאפן, wrong = פאלש, nothing = גארנישט (each a variant
//    of a keyword's word), none = גאָרנישט (exactly nil's word), count = צאל (an ordinary variant).
//  * mode-a/*.swift plain text; mode-b/* in the W03/W06 notation (markers only; placed by
//    ModeBFormatter with an empty spelling table, every other scalar written by hand).
//
// Decisions this file states (see evidence/W06/0089-tests-report.md):
//  * keywordCollision's `yiddish` is the keyword's own word (the table's exact spelling), also
//    when the name's word is only a variant of it.
//  * B→A of a name spelled as a keyword's variant writes the name as written when no lexicon word
//    or entry reads it (warning `untranslatedYiddish`, AB §6.2 step 2), and its lexicon or
//    dictionary English when one does; the keyword-variant warning itself needs a result field
//    that does not exist yet (held: keyword-variants/held/W06_7_KeywordVariantsResults.swift.txt).

import Foundation
import Testing
import GikhCore

/// Helpers of the W06_7_/W06_8_ suites.
enum KV7 {
    static let root = "keyword-variants"

    // Words, by scalar.
    static let initWord = "\u{05E9}\u{05D0}\u{05B7}\u{05E4}\u{05BF}\u{05DF}"
    static let initVariant = "\u{05E9}\u{05D0}\u{05E4}\u{05DF}"
    static let falseWord = "\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05DC}\u{05E9}"
    static let falseVariant = "\u{05E4}\u{05D0}\u{05DC}\u{05E9}"
    static let nilWord = "\u{05D2}\u{05D0}\u{05B8}\u{05E8}\u{05E0}\u{05D9}\u{05E9}\u{05D8}"
    static let nilVariant = "\u{05D2}\u{05D0}\u{05E8}\u{05E0}\u{05D9}\u{05E9}\u{05D8}"
    static let countWord = "\u{05E6}\u{05D0}\u{05B8}\u{05DC}"
    static let countVariant = "\u{05E6}\u{05D0}\u{05DC}"
    static let valueWord = "\u{05D5}\u{05D5}\u{05E2}\u{05E8}\u{05D8}"
    static let valueVariant = "\u{05F0}\u{05E2}\u{05E8}\u{05D8}"

    static func load(_ directory: String) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W06.rawText("\(root)/\(directory)/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W06.rawText("\(root)/\(directory)/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W06.rawText("\(root)/\(directory)/candidates.yaml"), file: "candidates.yaml"))
    }

    static func tableLexicon() throws -> Lexicon { try load("table") }
    static func wordsLexicon() throws -> Lexicon { try load("lexicon") }
    static func keywords() throws -> KeywordTable { try KeywordTable.generate(from: try tableLexicon()).table }
    static func spellings() throws -> SpellingTable { SpellingTable.generate(from: try tableLexicon()) }

    /// Keywords and spellings from table/, words from lexicon/ (as `gikh … --lexicon`).
    static func words(project: [DictionaryEntry] = []) throws -> ABDictionaries {
        ABDictionaries(
            keywords: try keywords(), lexicon: try wordsLexicon(), bibliotek: [], project: project,
            macrosAndSelectors: [], spellings: try spellings())
    }

    /// Keywords, spellings and words all from table/ (no name word is spelled like a keyword).
    static func table(project: [DictionaryEntry] = []) throws -> ABDictionaries {
        ABDictionaries(
            keywords: try keywords(), lexicon: try tableLexicon(), bibliotek: [], project: project,
            macrosAndSelectors: [], spellings: try spellings())
    }

    static func modeA(_ name: String) throws -> String { try W06.rawText("\(root)/mode-a/\(name).swift") }
    static func modeB(_ name: String) throws -> String { try W06.modeB("\(root)/mode-b/\(name)") }

    static func aToB(_ name: String, _ d: ABDictionaries) throws -> AToBResult {
        try AToB.transpile(try modeA(name), module: "Shop", dictionaries: d)
    }

    static func bToA(_ text: String, _ d: ABDictionaries) throws -> BToAResult {
        try BToA.transpile(text, gikhPath: "kv.gikh", module: "Shop", dictionaries: d, index: nil)
    }

    /// `build()` ↔ `שאפן()` in namespace Shop: a dictionary-3 entry whose Yiddish is a variant of init's word.
    static func buildEntry() throws -> DictionaryEntry {
        try W06.entry(.project, "Shop", "build()", initVariant + "()")
    }

    /// `total` ↔ `װערט`: a dictionary-3 entry whose Yiddish is an ordinary variant.
    static func totalEntry() throws -> DictionaryEntry {
        try W06.entry(.project, "Shop", "total", valueVariant)
    }

    static func collision(_ file: String, _ line: Int, _ column: Int, _ name: String, _ yiddish: String, _ keyword: String)
        -> String
    {
        "\(file):\(line):\(column): warning: \"\(name)\" would be written \"\(yiddish)\", the word of the keyword \"\(keyword)\"; the name stays English"
    }

    static func noEnglish(_ file: String, _ line: Int, _ column: Int, _ word: String) -> String {
        "\(file):\(line):\(column): warning: no English for \"\(word)\"; it stays as written in \"\(word)\""
    }

    static func noWord(_ file: String, _ line: Int, _ column: Int, _ word: String) -> String {
        "\(file):\(line):\(column): warning: no lexicon word for \"\(word)\"; it stays English in \"\(word)\""
    }

    /// The English spellings of every token the Mode B lexer reads as a keyword, in order.
    static func keywordUses(_ modeB: String) throws -> [String] {
        try ModeBLexer(keywords: try keywords()).lex(modeB).tokens.compactMap(\.keywordSpelling)
    }

    /// The 1-based scalar column of the `occurrence`-th `word` on `line` of `text`, by scanning.
    static func column(of word: String, line: Int, occurrence: Int = 0, in text: String) -> Int? {
        let lines = W06.lines(text)
        guard line >= 1, line <= lines.count else { return nil }
        let hay = Array(lines[line - 1].unicodeScalars)
        let needle = Array(word.unicodeScalars)
        var seen = 0
        var i = 0
        while i + needle.count <= hay.count {
            if Array(hay[i..<(i + needle.count)]) == needle {
                if seen == occurrence { return i + 1 }
                seen += 1
            }
            i += 1
        }
        return nil
    }
}

@Suite struct W06_7_KeywordVariants {

    // MARK: The fixture (guards; pass today)

    @Test func theTablesHoldKeywordVariantsAndOrdinaryVariants() throws {
        let rows = try KV7.spellings().rows.map { W06.fp($0.variant) + "->" + W06.fp($0.official) }
        let expected = [
            (KV7.initVariant, KV7.initWord), (KV7.falseVariant, KV7.falseWord), (KV7.nilVariant, KV7.nilWord),
            (KV7.countVariant, KV7.countWord), (KV7.valueVariant, KV7.valueWord),
        ].map { W06.fp($0.0) + "->" + W06.fp($0.1) }
        W06.expectLines(rows, expected, "spelling rows")
        let keywords = try KV7.keywords()
        #expect(keywords.english(forYiddish: KV7.initWord) == "init")
        #expect(keywords.english(forYiddish: KV7.falseWord) == "false")
        #expect(keywords.english(forYiddish: KV7.nilWord) == "nil")
        #expect(keywords.english(forYiddish: KV7.initVariant) == nil)
        #expect(keywords.english(forYiddish: KV7.countWord) == nil)
        let words = try KV7.wordsLexicon()
        #expect(words.entries(english: "create").map { W06.fp($0.yiddish) } == [W06.fp(KV7.initVariant)])
        #expect(words.entries(english: "wrong").map { W06.fp($0.yiddish) } == [W06.fp(KV7.falseVariant)])
        #expect(words.entries(english: "nothing").map { W06.fp($0.yiddish) } == [W06.fp(KV7.nilVariant)])
        #expect(words.entries(english: "none").map { W06.fp($0.yiddish) } == [W06.fp(KV7.nilWord)])
        #expect(words.entries(english: "count").map { W06.fp($0.yiddish) } == [W06.fp(KV7.countVariant)])
    }

    @Test func theHandCountedPositionsAreWhereTheWordsAre() throws {
        let names = try KV7.modeB("variant-names.gikh")
        #expect(KV7.column(of: KV7.initVariant, line: 1, in: names) == 11)
        #expect(KV7.column(of: KV7.falseVariant, line: 4, in: names) == 7)
        #expect(KV7.column(of: KV7.initVariant, line: 4, in: names) == 14)
        #expect(KV7.column(of: KV7.nilVariant, line: 5, in: names) == 7)
        #expect(KV7.column(of: KV7.falseVariant, line: 5, in: names) == 17)
        let one = try KV7.modeB("yiddish-name.gikh.expected")
        #expect(KV7.column(of: KV7.initVariant, line: 1, in: one) == 11)
        #expect(KV7.column(of: KV7.initVariant, line: 4, in: one) == 3)
    }

    // MARK: Item 1: a name whose written form would be a keyword's word, or a variant of one, stays English

    /// create = שאפן, wrong = פאלש, nothing = גארנישט: the lexicon's spellings are variants of the
    /// words of init, false, nil (today fmt respells them into those keywords); none = גאָרנישט is
    /// exactly nil's word (caught today); count = צאל is an ordinary variant and becomes צאָל.
    @Test func aToBKeepsANameEnglishWhenItsWrittenFormWouldBeAKeyword() throws {
        let r = try KV7.aToB("names", try KV7.words())
        W06.expectBytes(r.text, try KV7.modeB("names.gikh.expected"), "names: A→B text")
    }

    @Test func aToBWarnsKeywordCollisionAtEveryPlaceWithTheKeywordsWord() throws {
        let r = try KV7.aToB("names", try KV7.words())
        let f = "names.swift"
        W06.expectLines(
            W06.warningLines(r.warnings, file: f),
            [
                KV7.collision(f, 1, 6, "create", KV7.initWord, "init"),
                KV7.collision(f, 4, 5, "wrong", KV7.falseWord, "false"),
                KV7.collision(f, 4, 13, "create", KV7.initWord, "init"),
                KV7.collision(f, 5, 5, "nothing", KV7.nilWord, "nil"),
                KV7.collision(f, 5, 15, "wrong", KV7.falseWord, "false"),
                KV7.collision(f, 6, 5, "none", KV7.nilWord, "nil"),
                KV7.collision(f, 6, 12, "nothing", KV7.nilWord, "nil"),
            ], "names: warnings")
        #expect(
            r.warnings.map { W06.fp($0.kind) }.first == W06.fp(.keywordCollision(name: "create", yiddish: KV7.initWord, keyword: "init")),
            "the first warning's kind")
        W06.expectLines(r.untranslatedWords, [], "names: untranslatedWords")
        #expect(r.projectAdditions.isEmpty, "names: \(r.projectAdditions.map { W06.fp($0) })")
    }

    @Test func aNameExactlyAKeywordsWordStillCollides() throws {
        // Guard (passes today): `none` = גאָרנישט, exactly nil's word.
        let r = try AToB.transpile("let none = 1\n", module: "Shop", dictionaries: try KV7.words())
        W06.expectLines(
            W06.warningLines(r.warnings, file: "n.swift"), [KV7.collision("n.swift", 1, 5, "none", KV7.nilWord, "nil")],
            "none: warnings")
        #expect(try KV7.keywordUses(r.text) == ["let"])
    }

    @Test func anOrdinaryRespelledWordStillBecomesItsOfficialSpelling() throws {
        // Guard (passes today): count = צאל in the lexicon, written צאָל.
        let r = try AToB.transpile("let count = 1\n", module: "Shop", dictionaries: try KV7.words())
        #expect(W06.contains(r.text, KV7.countWord), "צאָל in \(W06.fp(r.text))")
        #expect(!W06.contains(r.text, KV7.countVariant), "no צאל in \(W06.fp(r.text))")
        W06.expectLines(W06.warningLines(r.warnings, file: "c.swift"), [], "count: warnings")
    }

    @Test func aDictionaryEntryWhoseYiddishIsAKeywordsVariantLeavesTheNameEnglish() throws {
        let r = try KV7.aToB("entry", try KV7.words(project: [try KV7.buildEntry()]))
        W06.expectBytes(r.text, try KV7.modeB("entry.gikh.expected"), "entry: A→B text")
        W06.expectLines(
            W06.warningLines(r.warnings, file: "entry.swift"),
            [
                KV7.collision("entry.swift", 1, 6, "build", KV7.initWord, "init"),
                KV7.collision("entry.swift", 4, 1, "build", KV7.initWord, "init"),
            ], "entry: warnings")
        #expect(r.projectAdditions.isEmpty, "entry: \(r.projectAdditions.map { W06.fp($0) })")
    }

    @Test func theseNamesRoundTripByteForByte() throws {
        let d = try KV7.words()
        let b = try KV7.aToB("names", d)
        let a = try KV7.bToA(b.text, d)
        W06.expectBytes(a.text, try KV7.modeA("names"), "names: A→B→A")
        W06.expectLines(W06.warningLines(a.warnings, file: "kv.gikh"), [], "names: B→A warnings")

        let e = try KV7.words(project: [try KV7.buildEntry()])
        let b2 = try KV7.aToB("entry", e)
        let a2 = try KV7.bToA(b2.text, e)
        W06.expectBytes(a2.text, try KV7.modeA("entry"), "entry: A→B→A")
        W06.expectLines(W06.warningLines(a2.warnings, file: "kv.gikh"), [], "entry: B→A warnings")
    }

    // MARK: Item 2: A→B's output holds no keyword made by respelling and is keyword-aware fmt form

    @Test func aToBOutputHasOnlyTheKeywordsOfTheInput() throws {
        let names = try KV7.aToB("names", try KV7.words())
        #expect(try KV7.keywordUses(names.text) == ["func", "let", "let", "let", "let"], "names")
        let entry = try KV7.aToB("entry", try KV7.words(project: [try KV7.buildEntry()]))
        #expect(try KV7.keywordUses(entry.text) == ["func"], "entry")
        let yiddish = try KV7.aToB("yiddish-name", try KV7.table())
        #expect(try KV7.keywordUses(yiddish.text) == ["func"], "yiddish-name")
    }

    @Test func aToBOutputIsAFixedPointOfTheKeywordAwareFormatter() throws {
        for (name, d) in [
            ("names", try KV7.words()), ("entry", try KV7.words(project: [try KV7.buildEntry()])),
            ("respelling", try KV7.words(project: [try KV7.totalEntry()])),
        ] {
            let r = try KV7.aToB(name, d)
            let f = try ModeBFormatter.format(r.text, spellings: try KV7.spellings(), keywords: try KV7.keywords())
            W06.expectBytes(f.text, r.text, "\(name): keyword-aware fmt of A→B's text")
            #expect(f.changes.isEmpty, "\(name): fmt changes \(f.changes.count)")
            #expect(f.keywordVariants.isEmpty, "\(name): keyword variants \(f.keywordVariants.map(\.message))")
        }
    }

    /// A Mode A name already written in Yiddish, spelled as init's variant: A→B keeps it as written
    /// (D-0052 item 6) and its last step must not respell it into the keyword (today it does).
    @Test func aModeANameSpelledAsAKeywordsVariantIsNotRespelledIntoTheKeyword() throws {
        let r = try KV7.aToB("yiddish-name", try KV7.table())
        W06.expectBytes(r.text, try KV7.modeB("yiddish-name.gikh.expected"), "yiddish-name: A→B text")
        W06.expectLines(
            W06.warningLines(r.warnings, file: "y.swift"),
            [KV7.noWord("y.swift", 1, 6, KV7.initVariant), KV7.noWord("y.swift", 4, 1, KV7.initVariant)],
            "yiddish-name: warnings")
        // A name left exactly as written needs no dictionary-3 entry (D-0051 item 6; today one is asked).
        #expect(r.projectAdditions.isEmpty, "yiddish-name: \(r.projectAdditions.map { W06.fp($0) })")
        let f = try ModeBFormatter.format(r.text, spellings: try KV7.spellings(), keywords: try KV7.keywords())
        W06.expectBytes(f.text, r.text, "yiddish-name: keyword-aware fmt of A→B's text")
        #expect(
            f.keywordVariants.map { "\($0.position.line):\($0.position.column) \($0.keyword)" } == ["1:11 init", "4:3 init"],
            "what fmt and verify will report in the output")
    }

    // MARK: Item 3: B→A reads a keyword's variant as the name the build compiles

    @Test func bToAKeepsAKeywordsVariantAsTheNameWhenNoWordReadsIt() throws {
        let a = try KV7.bToA(try KV7.modeB("variant-names.gikh"), try KV7.table())
        W06.expectBytes(a.text, try KV7.modeA("variant-names"), "variant-names: B→A text (no init, false, nil)")
        let f = "kv.gikh"
        W06.expectLines(
            W06.warningLines(a.warnings, file: f),
            [
                KV7.noEnglish(f, 1, 11, KV7.initVariant),
                KV7.noEnglish(f, 4, 7, KV7.falseVariant),
                KV7.noEnglish(f, 4, 14, KV7.initVariant),
                KV7.noEnglish(f, 5, 7, KV7.nilVariant),
                KV7.noEnglish(f, 5, 17, KV7.falseVariant),
            ], "variant-names: B→A warnings")
    }

    @Test func bToAOfAModeANameSpelledAsAVariantRoundTrips() throws {
        let d = try KV7.table()
        let b = try KV7.aToB("yiddish-name", d)
        let a = try KV7.bToA(b.text, d)
        W06.expectBytes(a.text, try KV7.modeA("yiddish-name"), "yiddish-name: A→B→A")
        W06.expectLines(
            W06.warningLines(a.warnings, file: "kv.gikh"),
            [KV7.noEnglish("kv.gikh", 1, 11, KV7.initVariant), KV7.noEnglish("kv.gikh", 4, 3, KV7.initVariant)],
            "yiddish-name: B→A warnings")
    }

    @Test func bToAOutputNeverHoldsAKeywordTheModeBDidNotHave() throws {
        let a = try KV7.bToA(try KV7.modeB("variant-names.gikh"), try KV7.table())
        let lines = W06.lines(a.text)
        #expect(lines.count == 6, "\(lines.count) lines")
        if lines.count == 6 {
            #expect(W06.sameBytes(lines[0], "func \(KV7.initVariant)() {"), "line 1: \(W06.fp(lines[0]))")
            #expect(!W06.contains(a.text, "init") && !W06.contains(a.text, "false") && !W06.contains(a.text, "nil"))
        }
    }

    // MARK: Item 4: no lexicon word or dictionary entry is respelled onto a keyword's word in B→A

    @Test func bToAReadsALexiconWordSpelledAsAKeywordsVariantAsThatWord() throws {
        let a = try KV7.bToA(try KV7.modeB("variant-names.gikh"), try KV7.words())
        W06.expectBytes(a.text, try KV7.modeA("variant-names-read"), "variant-names with the words: B→A text")
        W06.expectLines(W06.warningLines(a.warnings, file: "kv.gikh"), [], "variant-names with the words: warnings")
    }

    @Test func bToAReadsADictionaryEntrySpelledAsAKeywordsVariantAsThatEntry() throws {
        let a = try KV7.bToA(try KV7.modeB("yiddish-name.gikh.expected"), try KV7.table(project: [try KV7.buildEntry()]))
        W06.expectBytes(a.text, try KV7.modeA("entry"), "entry by dictionary 3: B→A text")
        W06.expectLines(W06.warningLines(a.warnings, file: "kv.gikh"), [], "entry by dictionary 3: warnings")
    }

    // MARK: Item 5: the plain respelling path, end to end (tamper T8; passes today)

    @Test func anOrdinaryVariantInTheLexiconAndInADictionaryEntryRoundTrips() throws {
        let d = try KV7.words(project: [try KV7.totalEntry()])
        let b = try KV7.aToB("respelling", d)
        W06.expectBytes(b.text, try KV7.modeB("respelling.gikh.expected"), "respelling: A→B text (official spellings)")
        W06.expectLines(W06.warningLines(b.warnings, file: "respelling.swift"), [], "respelling: A→B warnings")
        #expect(b.projectAdditions.isEmpty, "respelling: \(b.projectAdditions.map { W06.fp($0) })")
        let a = try KV7.bToA(b.text, d)
        W06.expectBytes(a.text, try KV7.modeA("respelling"), "respelling: A→B→A")
        W06.expectLines(W06.warningLines(a.warnings, file: "kv.gikh"), [], "respelling: B→A warnings")
    }

    @Test func bToARespellsTheLexiconAndTheEntryToMatchAFileWrittenWithVariants() throws {
        // The Mode B is written with the variants (not fmt form): B→A formats it first; the entry
        // (װערט) and the lexicon word (צאל) are compared in the same spelling.
        let d = try KV7.words(project: [try KV7.totalEntry()])
        let modeB = "לאז \(KV7.countVariant) = 1\nלאז \(KV7.valueVariant) = \(KV7.countVariant) + 1\n"
        let a = try KV7.bToA(modeB, d)
        W06.expectBytes(a.text, try KV7.modeA("respelling"), "variants: B→A")
        W06.expectLines(W06.warningLines(a.warnings, file: "kv.gikh"), [], "variants: B→A warnings")
        let official = "לאז \(KV7.countWord) = 1\nלאז \(KV7.valueWord) = \(KV7.countWord) + 1\n"
        W06.expectBytes(try KV7.bToA(official, d).text, try KV7.modeA("respelling"), "official spellings: B→A")
    }
}
