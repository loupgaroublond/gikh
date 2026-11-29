// W05.10 (hash half): `fmt` does not turn a name after `#` into a `#` keyword through spelling
// variants (task 0088, decision D-0049). Own small tables and fixtures under
// Tests/Fixtures/W05/hash-keywords; no new API is needed (the keyword-aware overload of
// `ModeBFormatter.format` and `KeywordVariant` exist since task 0085).
//
// Settled points (the report lists them):
//  * The name is the word token written directly after `#` (maqaf-joined words are one token).
//    "Would be a keyword" means: `#` + the name with every spelling variant rewritten (and
//    normalized) is exactly (scalars) the Yiddish text of a `#` keyword row.
//  * Then the WHOLE name stays as written (no word of it is rewritten) and one `KeywordVariant`
//    is listed: `variant` = `#` + the name as written, `official` = the keyword row's Yiddish text
//    (with the `#`), `keyword` = the row's English text (with the `#`), `position` = the `#`,
//    `message` = the D-0045 template. `verify` reports the same with `.spellingVariant` and its
//    keyword property, at the same position.
//  * A name that would not be exactly a keyword's text is rewritten word by word as before, and
//    is not listed.
//  * `#` followed by a backticked word, or by a space and a word, is not a `#` keyword: ordinary rules.

import Testing
import GikhCore

enum HK {
    static let root = "W05/hash-keywords"
    static let maqaf = "\u{05BE}"
    /// `פאראן` and `#available`'s word.
    static let availableVariant = "\u{05E4}\u{05D0}\u{05E8}\u{05D0}\u{05DF}"
    static let availableOfficial = "\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05E8}\u{05D0}\u{05B7}\u{05DF}"
    /// The two words of `#colorLiteral`.
    static let colorVariant = "\u{05E7}\u{05D0}\u{05DC}\u{05D9}\u{05E8}"
    static let colorOfficial = "\u{05E7}\u{05D0}\u{05B8}\u{05DC}\u{05D9}\u{05E8}"
    static let literalVariant = "\u{05DC}\u{05D9}\u{05D8}\u{05E2}\u{05E8}\u{05D0}\u{05DC}"
    static let literalOfficial = "\u{05DC}\u{05D9}\u{05D8}\u{05E2}\u{05E8}\u{05D0}\u{05B7}\u{05DC}"
    /// A macro's name with an ordinary variant.
    static let nameVariant = "\u{05E0}\u{05D0}\u{05B8}\u{05DE}\u{05E2}\u{05DF}"
    static let nameOfficial = "\u{05E0}\u{05D0}\u{05DE}\u{05E2}\u{05DF}"

    static let availableText = "#" + availableOfficial
    static let colorLiteralText = "#" + colorOfficial + maqaf + literalOfficial
    static let ifText = "#\u{05D0}\u{05D5}\u{05D9}\u{05D1}"

    static func keywords() throws -> KeywordTable {
        try KeywordTable(rows: [
            KeywordRow(english: "let", yiddish: "\u{05DC}\u{05D0}\u{05D6}", tier: .canonical),
            KeywordRow(english: "#available", yiddish: availableText, tier: .canonical),
            KeywordRow(english: "#colorLiteral", yiddish: colorLiteralText, tier: .canonical),
            KeywordRow(english: "#if", yiddish: ifText, tier: .canonical),
        ])
    }

    static func spellings() throws -> SpellingTable {
        try SpellingTable(rows: [
            SpellingRow(variant: availableVariant, official: availableOfficial),
            SpellingRow(variant: colorVariant, official: colorOfficial),
            SpellingRow(variant: literalVariant, official: literalOfficial),
            SpellingRow(variant: nameVariant, official: nameOfficial),
        ])
    }

    static func verifier() throws -> Verifier {
        Verifier(keywords: try keywords(), spellings: try spellings(), fallbacks: try W05.fallbacks())
    }

    static func fixture(_ name: String) throws -> String { try W05.decoded("\(root)/\(name)") }

    static func fmt(_ text: String) throws -> FormattedModeB {
        try ModeBFormatter.format(text, spellings: try spellings(), keywords: try keywords())
    }

    // The variants as written (with `#`), by file line of code.gikh.
    static let available = "#" + availableVariant
    static let colorBoth = "#" + colorVariant + maqaf + literalVariant
    static let colorSecondOfficial = "#" + colorVariant + maqaf + literalOfficial
    static let colorFirstOfficial = "#" + colorOfficial + maqaf + literalVariant

    static func msg(_ variant: String, _ official: String, _ english: String) -> String {
        KV.keywordMessage(variant: variant, official: official, english: english)
    }
}

@Suite struct W05_10_HashKeywordVariants {

    /// (line, variant as written, official, English) of the five lines of code.gikh with a hash-keyword name,
    /// line 10 twice; the positions are found by scanning, in the file passed.
    static let expected: [(line: Int, occurrence: Int, variant: String, official: String, english: String)] = [
        (1, 0, HK.available, HK.availableText, "#available"),
        (2, 0, HK.colorBoth, HK.colorLiteralText, "#colorLiteral"),
        (3, 0, HK.colorSecondOfficial, HK.colorLiteralText, "#colorLiteral"),
        (4, 0, HK.colorFirstOfficial, HK.colorLiteralText, "#colorLiteral"),
        (10, 0, HK.available, HK.availableText, "#available"),
        (10, 0, HK.colorBoth, HK.colorLiteralText, "#colorLiteral"),
    ]

    /// `line:column: message` of each expected hash-keyword variant, positions from a scalar scan of `text`.
    static func expectedLines(in text: String) throws -> [String] {
        try expected.map {
            let column = try #require(KV.column(of: $0.variant, line: $0.line, occurrence: $0.occurrence, in: text))
            return fpLine($0.line, column, HK.msg($0.variant, $0.official, $0.english))
        }
    }

    // MARK: The fixture and the hand count

    @Test func theTablesAreWhatTheFixturesAssume() throws {
        let s = try HK.spellings()
        #expect(s.official(forVariant: HK.availableVariant).map { fp($0) } == fp(HK.availableOfficial))
        let k = try HK.keywords()
        #expect(k.english(forYiddish: HK.availableText) == "#available")
        #expect(k.english(forYiddish: HK.availableOfficial) == nil)  // no keyword has the bare word
        #expect(k.english(forYiddish: HK.colorLiteralText) == "#colorLiteral")
    }

    @Test func thePositionsAreWhatTheHandCountSays() throws {
        // `לאז א = #…`: with no markers the `#` is at column 9; after ⟨RLM⟩⟨RLI⟩ at column 11.
        #expect(KV.column(of: HK.available, line: 1, in: try HK.fixture("code.gikh")) == 9)
        #expect(KV.column(of: HK.available, line: 1, in: try HK.fixture("code.expected")) == 11)
    }

    // MARK: Defect: fmt leaves the whole name alone and lists it

    @Test func aNameThatWouldBecomeAHashKeywordIsLeftAsWrittenAndTheRestIsFormatted() throws {
        let input = try HK.fixture("code.gikh")
        expectBytes(try HK.fmt(input).text, try HK.fixture("code.expected"), "code.gikh")
    }

    @Test func eachSuchNameIsListedWithTheHashKeyword() throws {
        let input = try HK.fixture("code.gikh")
        let found = try HK.fmt(input).keywordVariants
        #expect(found.map { fpLine($0.position.line, $0.position.column, $0.message) } == (try Self.expectedLines(in: input)))
        #expect(found.map { $0.keyword } == Self.expected.map { $0.english })
        #expect(found.map { fp($0.variant) } == Self.expected.map { fp($0.variant) })
        #expect(found.map { fp($0.official) } == Self.expected.map { fp($0.official) })
    }

    @Test func onlyTheOrdinaryRewritesAreChanges() throws {
        let input = try HK.fixture("code.gikh")
        let changes = try HK.fmt(input).changes
        func at(_ word: String, _ line: Int) throws -> String {
            // The position of the word itself (after the `#`), by scalar scan.
            let hash = try #require(KV.column(of: "#" + word, line: line, in: input))
            let lines = input.split(separator: "\n", omittingEmptySubsequences: false)
            let prefix = Array(lines[line - 1].unicodeScalars.prefix(hash))  // up to and including `#`
            var offset = 0, utf8 = 0
            for l in lines.prefix(line - 1) { offset += l.unicodeScalars.count + 1; utf8 += l.utf8.count + 1 }
            offset += prefix.count
            utf8 += prefix.reduce(0) { $0 + String($1).utf8.count }
            return fp(pos(offset, utf8, line, hash + 1))
        }
        let expected = [
            "change(spellingVariant(\(fp(HK.colorVariant)), \(fp(HK.colorOfficial))) at \(try at(HK.colorVariant, 5)))",
            "change(spellingVariant(\(fp(HK.colorVariant)), \(fp(HK.colorOfficial))) at \(try at(HK.colorVariant, 6)))",
            "change(spellingVariant(\(fp(HK.nameVariant)), \(fp(HK.nameOfficial))) at \(try at(HK.nameVariant, 7)))",
        ]
        #expect(changes.map { fp($0) } == expected)
    }

    @Test func fmtOutputIsAFixedPointWithTheSameListing() throws {
        let expectedText = try HK.fixture("code.expected")
        let once = try HK.fmt(expectedText)
        expectBytes(once.text, expectedText, "fmt(expected)")
        #expect(once.changes.isEmpty, "\(once.changes.map { fp($0) })")
        #expect(once.keywordVariants.count == Self.expected.count)
        let input = try HK.fmt(try HK.fixture("code.gikh")).text
        expectBytes(try HK.fmt(input).text, input, "fmt(fmt(x))")
    }

    @Test func fmtNeverProducesAHashKeywordTextTheInputLacked() throws {
        let input = try HK.fixture("code.gikh")
        let output = try HK.fmt(input).text
        for row in try HK.keywords().rows where row.english.hasPrefix("#") {
            let needle = Array(row.yiddish.unicodeScalars)
            func count(_ text: String) -> Int {
                let hay = Array(text.unicodeScalars)
                guard hay.count >= needle.count else { return 0 }
                return (0...(hay.count - needle.count)).filter { Array(hay[$0..<($0 + needle.count)]) == needle }.count
            }
            #expect(count(output) <= count(input), "\(row.english): in \(count(input)), out \(count(output))")
        }
    }

    // MARK: Defect: verify reports it

    @Test func verifyReportsEachSuchNameWithTheKeywordVariantMessage() throws {
        let text = try HK.fixture("code.expected")
        let problems = try HK.verifier().verify(text, gikhPath: "/fixtures/hash.gikh")
        #expect(problems.map { fpLine($0) } == (try Self.expectedLines(in: text)))
    }

    @Test func verifyOnTheFormattedFileReportsWhatFmtWarnedAbout() throws {
        let result = try HK.fmt(try HK.fixture("code.gikh"))
        #expect(!result.keywordVariants.isEmpty)
        let problems = try HK.verifier().verify(result.text, gikhPath: "/fixtures/hash.gikh")
        #expect(problems.map { $0.message } == result.keywordVariants.map { $0.message })
    }

    // MARK: Guards (pass today)

    @Test func aNameThatIsNotExactlyAKeywordsTextIsRewrittenAsBefore() throws {
        // Lines 5 to 7 of code.gikh: only some words of a multi-word name match; a part of the name;
        // a macro's name with an ordinary variant. No listing.
        let lines = try HK.fixture("code.gikh").split(separator: "\n", omittingEmptySubsequences: false)
        let input = lines[4...6].joined(separator: "\n") + "\n"
        let expectedLines = try HK.fixture("code.expected").split(separator: "\n", omittingEmptySubsequences: false)
        let result = try HK.fmt(input)
        expectBytes(result.text, expectedLines[4...6].joined(separator: "\n") + "\n", "lines 5 to 7")
        #expect(result.keywordVariants.isEmpty)
        #expect(result.changes.count == 3)
    }

    @Test func theExactKeywordTextAndAStringAndACommentAreNeitherChangedNorListed() throws {
        let text = try HK.fixture("verify-clean.gikh")
        let result = try HK.fmt(text)
        expectBytes(result.text, text, "verify-clean.gikh is fmt form")
        #expect(result.keywordVariants.isEmpty)
        #expect(result.changes.isEmpty)
        #expect(try HK.verifier().verify(text, gikhPath: "/fixtures/clean.gikh").isEmpty)
    }

    @Test func hashFollowedByBackticksOrASpaceFollowsTheOrdinaryRules() throws {
        // Neither is a `#` keyword: the variant is rewritten, nothing is listed.
        let result = try HK.fmt(try HK.fixture("edge.gikh"))
        expectBytes(result.text, try HK.fixture("edge.expected"), "edge.gikh")
        #expect(result.keywordVariants.isEmpty)
    }

    @Test func theTableOnlyOverloadStillRewritesEveryVariant() throws {
        let input = try HK.fixture("code.gikh")
        let result = try ModeBFormatter.format(input, spellings: try HK.spellings())
        // lines 1:1, 2:2, 3:1, 4:1, 5:1, 6:1, 7:1, 10:3
        #expect(result.changes.count == 11, "\(result.changes.map { fp($0) })")
        #expect(result.keywordVariants.isEmpty)
    }

    @Test func theFormattedFilesRoundTripByteForByte() throws {
        let keywords = try HK.keywords()
        let formatted = try HK.fmt(try HK.fixture("code.gikh")).text
        for (name, text) in [("code.expected", try HK.fixture("code.expected")), ("fmt(code.gikh)", formatted)] {
            let modeC = try BToC.transpile(
                text, gikhPath: "/fixtures/hash.gikh",
                dictionaries: ModeCDictionaries(keywords: keywords, fallbacks: try W05.fallbacks()))
            let back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
            expectBytes(back, text, "\(name): B→C→B")
        }
    }
}
