// Task 0186 (D-0141, D-0152 item 3): `gikh fmt` rewrites the two-letter spelling of a keyword's
// digraphs (וו, וי, יי) to the ligature form (װ, ױ, ײ), and `verify` reports it as any other
// non-official spelling. Every other variant of a keyword is still left as written and reported
// (task 0085, D-0045): only the two-letter spelling of an official ligature is rewritten.

import Testing
import GikhCore

@Suite struct T0186_KeywordTwoLetterForms {

    static let vav = "\u{05D5}"
    static let yud = "\u{05D9}"
    static let tsveyVovn = "\u{05F0}"
    static let vovYud = "\u{05F1}"
    static let tsveyYudn = "\u{05F2}"
    /// אויב and אױב: the keyword `if`, two letters and official.
    static let ifTwoLetters = "\u{05D0}\u{05D5}\u{05D9}\u{05D1}"
    static let ifOfficial = "\u{05D0}\u{05F1}\u{05D1}"

    /// The text without bidi markers.
    static func bare(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for s in text.unicodeScalars where s.value != 0x200F && !(0x2066...0x2069).contains(s.value) {
            out.append(s)
        }
        return String(out)
    }

    /// Every ligature written as its two letters. By scalars: ײַ is one character, so a
    /// replacement by characters would not see its ײ.
    static func twoLetters(_ word: String) -> String {
        var out = String.UnicodeScalarView()
        for s in word.unicodeScalars {
            switch String(s) {
            case tsveyVovn: out.append(contentsOf: (vav + vav).unicodeScalars)
            case vovYud: out.append(contentsOf: (vav + yud).unicodeScalars)
            case tsveyYudn: out.append(contentsOf: (yud + yud).unicodeScalars)
            default: out.append(s)
            }
        }
        return String(out)
    }

    static func fmt(_ text: String) throws -> FormattedModeB {
        try ModeBFormatter.format(text, spellings: .compiled, keywords: .compiled)
    }

    @Test func theTwoLetterSpellingOfIfIsRewritten() throws {
        let result = try Self.fmt("\(Self.ifTwoLetters) x {}\n")
        expectScalars(Self.bare(result.text), "\(Self.ifOfficial) x {}\n", "fmt")
        #expect(result.keywordVariants.isEmpty)
        #expect(result.changes.map(\.kind) == [.spellingVariant(variant: Self.ifTwoLetters, official: Self.ifOfficial)])
        #expect(result.changes.map(\.position.column) == [1])
    }

    @Test func everyKeywordWithALigatureIsRewrittenFromItsTwoLetterSpelling() throws {
        var checked = 0
        for row in KeywordTable.compiled.rows {
            let two = Self.twoLetters(row.yiddish)
            guard !two.unicodeScalars.elementsEqual(row.yiddish.unicodeScalars) else { continue }
            checked += 1
            let result = try Self.fmt(two + "\n")
            expectScalars(Self.bare(result.text), row.yiddish + "\n", row.english)
            #expect(result.keywordVariants.isEmpty, "\(row.english)")
            // fmt of the result changes nothing more.
            expectScalars(try Self.fmt(result.text).text, result.text, "\(row.english), again")
        }
        // The six of the first keyword list, at least (D-0141).
        #expect(checked >= 6)
    }

    @Test func verifyReportsItAsANonOfficialSpelling() throws {
        let verifier = Verifier(keywords: .compiled, spellings: .compiled, fallbacks: .builtIn)
        let formatted = try Self.fmt("\(Self.ifOfficial) x {}\n").text
        let written = Self.twoLetters(formatted)
        let problems = verifier.verify(written, gikhPath: "a.gikh")
        #expect(problems.count == 1)
        let problem = try #require(problems.first)
        #expect(problem.kind == .spellingVariant(variant: Self.ifTwoLetters, official: Self.ifOfficial))
        #expect(problem.keyword == nil)
        expectScalars(
            problem.message,
            "non-official spelling \"\(Self.ifTwoLetters)\"; the official spelling is \"\(Self.ifOfficial)\"", "message")
    }

    @Test func inBackticksItIsRewrittenLikeAnyOtherVariant() throws {
        let result = try Self.fmt("let `\(Self.ifTwoLetters)` = 1\n")
        expectScalars(Self.bare(result.text), "let `\(Self.ifOfficial)` = 1\n", "fmt")
        #expect(result.keywordVariants.isEmpty)
    }

    // The rule of task 0085 stands for every other variant of a keyword.

    /// שאַפֿן (`init`) with the unpointed שאפן as its variant; וועקסל (`switch`, two letters
    /// official, as in the fixtures of W05) with the ligature spelling as its variant.
    static let initOfficial = "\u{05E9}\u{05D0}\u{05B7}\u{05E4}\u{05BF}\u{05DF}"
    static let initVariant = "\u{05E9}\u{05D0}\u{05E4}\u{05DF}"
    static let switchOfficial = "\u{05D5}\u{05D5}\u{05E2}\u{05E7}\u{05E1}\u{05DC}"
    static let switchVariant = "\u{05F0}\u{05E2}\u{05E7}\u{05E1}\u{05DC}"

    static func ownTables() throws -> (KeywordTable, SpellingTable) {
        (
            try KeywordTable(rows: [
                KeywordRow(english: "init", yiddish: initOfficial, tier: .canonical),
                KeywordRow(english: "switch", yiddish: switchOfficial, tier: .canonical),
            ]),
            try SpellingTable(rows: [
                SpellingRow(variant: initVariant, official: initOfficial),
                SpellingRow(variant: switchVariant, official: switchOfficial),
            ])
        )
    }

    @Test func aVariantThatIsNotTheTwoLetterSpellingIsStillLeftAndListed() throws {
        let (keywords, spellings) = try Self.ownTables()
        let input = "\(Self.initVariant)()\n"
        let result = try ModeBFormatter.format(input, spellings: spellings, keywords: keywords)
        expectScalars(Self.bare(result.text), input, "fmt")
        #expect(result.changes.isEmpty)
        #expect(result.keywordVariants.map(\.keyword) == ["init"])
    }

    @Test func aLigatureSpellingOfATwoLetterOfficialWordIsStillLeftAndListed() throws {
        let (keywords, spellings) = try Self.ownTables()
        let input = "\(Self.switchVariant) x {}\n"
        let result = try ModeBFormatter.format(input, spellings: spellings, keywords: keywords)
        expectScalars(Self.bare(result.text), input, "fmt")
        #expect(result.changes.isEmpty)
        #expect(result.keywordVariants.map(\.keyword) == ["switch"])
    }
}
