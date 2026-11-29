// W05.9: a spelling variant of a keyword's word is never rewritten into the keyword; `verify`
// reports it (task 0085, decision D-0045, QUESTIONS E8, review finding F1).
//
// Fixtures: Tests/Fixtures/W05/keyword-variants (its own lexicon: keywords with and without
// variants, a non-keyword entry with a variant). Everything here compiles against today's API:
// `verify` already holds the keyword table, so its new wording is tested through
// `Verifier.verify(_:gikhPath:)` and `VerifyProblem.message`. The tests of the new `fmt` overload
// need a declaration that does not exist yet and are held back in
// Tests/Fixtures/W05/keyword-variants/held/W05_9_KeywordVariantsFmt.swift.txt.
//
// The message (docs/fmt-and-verify.md section 6.2, to be added by the fix):
//   "<variant>" is a spelling variant of the keyword "<official>" (<english>); write it as
//   "<official>" if the keyword is meant, or in backticks if it is a name
// where <english> is the keyword's English word and quotes are plain ASCII.

import Testing
import GikhCore

/// Helpers of the W05_9_ suites (own fixture lexicon; never reads `lexicon/`).
enum KV {
    static let root = "W05/keyword-variants"

    // The words, by scalar (stored form).
    /// `init`'s word without points, a variant.
    static let initVariant = "\u{05E9}\u{05D0}\u{05E4}\u{05DF}"
    /// `init`'s word, official.
    static let initOfficial = "\u{05E9}\u{05D0}\u{05B7}\u{05E4}\u{05BF}\u{05DF}"
    /// `false`'s word without points, a variant.
    static let falseVariant = "\u{05E4}\u{05D0}\u{05DC}\u{05E9}"
    static let falseOfficial = "\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05DC}\u{05E9}"
    /// A non-keyword entry's variant (ligature) and official spelling.
    static let valueVariant = "\u{05F0}\u{05E2}\u{05E8}\u{05D8}"
    static let valueOfficial = "\u{05D5}\u{05D5}\u{05E2}\u{05E8}\u{05D8}"

    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W05.decoded("\(root)/lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W05.decoded("\(root)/lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W05.decoded("\(root)/lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    static func keywords() throws -> KeywordTable { try KeywordTable.generate(from: try lexicon()).table }

    static func spellings() throws -> SpellingTable { SpellingTable.generate(from: try lexicon()) }

    static func verifier() throws -> Verifier {
        Verifier(keywords: try keywords(), spellings: try spellings(), fallbacks: try W05.fallbacks())
    }

    static func fixture(_ name: String) throws -> String { try W05.decoded("\(root)/\(name)") }

    /// The 1-based column, in scalars, of the `occurrence`-th (0-based) occurrence of `word` on
    /// `line` (1-based) of `text`; found by scanning the scalars, independent of the tool.
    static func column(of word: String, line: Int, occurrence: Int = 0, in text: String) -> Int? {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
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

    /// The message of a keyword variant (`verify`'s text after `<file>:<line>:<column>: `, and the
    /// text after `warning: ` of `gikh fmt`).
    static func keywordMessage(variant: String, official: String, english: String) -> String {
        "\"\(variant)\" is a spelling variant of the keyword \"\(official)\" (\(english)); write it as \"\(official)\" if the keyword is meant, or in backticks if it is a name"
    }

    static func ordinaryMessage(variant: String, official: String) -> String {
        "non-official spelling \"\(variant)\"; the official spelling is \"\(official)\""
    }

    static let initMessage = keywordMessage(variant: initVariant, official: initOfficial, english: "init")
    static let falseMessage = keywordMessage(variant: falseVariant, official: falseOfficial, english: "false")
}

@Suite struct W05_9_KeywordVariants {

    // MARK: The fixture itself

    @Test func theFixtureLexiconHasKeywordsWithAndWithoutVariantsAndANonKeywordVariant() throws {
        let rows = try KV.spellings().rows
        #expect(
            rows.map { fp($0) }
                == [
                    fp(SpellingRow(variant: KV.initVariant, official: KV.initOfficial)),
                    fp(SpellingRow(variant: KV.falseVariant, official: KV.falseOfficial)),
                    fp(SpellingRow(variant: KV.valueVariant, official: KV.valueOfficial)),
                ])
        let keywords = try KV.keywords()
        #expect(keywords.english(forYiddish: KV.initOfficial) == "init")
        #expect(keywords.english(forYiddish: KV.falseOfficial) == "false")
        #expect(keywords.english(forYiddish: KV.valueOfficial) == nil)
        #expect(keywords.english(forYiddish: "\u{05DC}\u{05D0}\u{05D6}") == "let")  // a keyword without variants
    }

    // MARK: verify reports each keyword variant

    /// The positions are found by scanning the fixture's scalars, not taken from the tool.
    @Test func verifyReportsEveryUnbacktickedKeywordVariantInFileOrder() throws {
        let text = try KV.fixture("code.expected")
        let problems = try KV.verifier().verify(text, gikhPath: "code.gikh")
        func col(_ word: String, _ line: Int, _ n: Int = 0) throws -> Int {
            try #require(KV.column(of: word, line: line, occurrence: n, in: text))
        }
        let expected = [
            fpLine(1, try col(KV.initVariant, 1), KV.initMessage),
            fpLine(2, try col(KV.falseVariant, 2), KV.falseMessage),
            fpLine(4, try col(KV.initVariant, 4), KV.initMessage),
            fpLine(10, try col(KV.initVariant, 10), KV.initMessage),
            fpLine(10, try col(KV.falseVariant, 10), KV.falseMessage),
        ]
        #expect(problems.map { fpLine($0) } == expected)
    }

    @Test func thePositionsAreWhatTheHandCountSays() throws {
        // `⟨RLM⟩⟨RLI⟩פונקציע שאפן() {`: two markers, the 7-letter keyword, a space, so column 11.
        let text = try KV.fixture("code.expected")
        #expect(KV.column(of: KV.initVariant, line: 1, in: text) == 11)
        // `⟨RLM⟩    ⟨RLI⟩לאז א = פאלש`: marker, 4 spaces, marker, `לאז א = ` (8), so column 15.
        #expect(KV.column(of: KV.falseVariant, line: 2, in: text) == 15)
    }

    @Test func aNonKeywordVariantKeepsItsOldMessageNextToKeywordVariants() throws {
        let text = try KV.fixture("verify-mixed.gikh")
        let problems = try KV.verifier().verify(text, gikhPath: "mixed.gikh")
        func col(_ word: String, _ line: Int) throws -> Int {
            try #require(KV.column(of: word, line: line, in: text))
        }
        let expected = [
            fpLine(1, try col(KV.valueVariant, 1), KV.ordinaryMessage(variant: KV.valueVariant, official: KV.valueOfficial)),
            fpLine(2, try col(KV.initVariant, 2), KV.initMessage),
            fpLine(4, try col(KV.falseVariant, 4), KV.falseMessage),
        ]
        #expect(problems.map { fpLine($0) } == expected)
    }

    @Test func aBackticksWordIsNeverReported() throws {
        let text = try KV.fixture("verify-mixed.gikh")
        let problems = try KV.verifier().verify(text, gikhPath: "mixed.gikh")
        #expect(problems.filter { $0.position.line == 3 }.isEmpty, "line 3 is `שאפן`: \(problems.map { fpLine($0) })")
    }

    @Test func aFileWithoutKeywordVariantsHasNoProblem() throws {
        // Exact keyword spellings, a variant inside a comment and a string,
        // the non-keyword entry's official spelling.
        let text = try KV.fixture("verify-clean.gikh")
        let problems = try KV.verifier().verify(text, gikhPath: "clean.gikh")
        #expect(problems.isEmpty, "\(problems.map { fpLine($0) })")
    }

    @Test func aVariantInACommentOrAStringIsNotReported() throws {
        let text = try KV.fixture("code.expected")
        let problems = try KV.verifier().verify(text, gikhPath: "code.gikh")
        // Line 8 is the comment, line 9 the string; line 11 is a backticked non-keyword word.
        #expect(problems.filter { [8, 9, 11].contains($0.position.line) }.isEmpty, "\(problems.map { fpLine($0) })")
    }

    // MARK: Guards that pass today and must keep passing

    @Test func theKeywordsExactSpellingAndANonKeywordsOfficialSpellingAreNotVariants() throws {
        let s = try KV.spellings()
        #expect(s.official(forVariant: KV.initOfficial) == nil)
        #expect(s.official(forVariant: KV.falseOfficial) == nil)
        #expect(s.official(forVariant: KV.valueOfficial) == nil)
    }

    @Test func theFormattedFileRoundTripsByteForByte() throws {
        // fmt's expected output keeps the names `שאפן`, `פאלש` as written; B→C→B gives it back.
        for name in ["code.expected", "verify-clean.gikh"] {
            let text = try KV.fixture(name)
            let keywords = try KV.keywords()
            let modeC = try BToC.transpile(
                text, gikhPath: "/fixtures/kv.gikh",
                dictionaries: ModeCDictionaries(keywords: keywords, fallbacks: try W05.fallbacks()))
            let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
            expectBytes(back, text, "\(name): B→C→B")
        }
    }

    @Test func theTableOnlyOverloadOfFmtStillRewritesEverything() throws {
        // `ModeBFormatter.format(_:spellings:)` knows no keywords: it keeps rewriting every recorded
        // variant (the locked W05 fmt/spelling fixture rewrites a variant of `switch`). The fix adds an
        // overload; this one does not change.
        let input = try KV.fixture("code.gikh")
        let result = try ModeBFormatter.format(input, spellings: try KV.spellings())
        // 4 init variants (lines 1, 4, 7, 10), 2 false variants (2, 10), 2 value variants (3, 11).
        #expect(result.changes.count == 8, "\(result.changes.map { fp($0) })")
    }
}
