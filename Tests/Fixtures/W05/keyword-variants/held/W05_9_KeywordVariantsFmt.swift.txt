// W05.9 (fmt half): `gikh fmt`'s spelling step leaves a keyword's variant alone (task 0085, D-0045).
// HELD BACK: needs the declarations below, which do not exist yet. To be added as
// Tests/GikhCoreTests/W05_9_KeywordVariantsFmt.swift once they do (it uses `KV` and the fixtures of
// W05_9_KeywordVariants.swift).
//
// Assumed declarations (GikhCore, public):
//
//   public struct KeywordVariant: Hashable, Sendable {
//       public var variant: String      // as written, stored form
//       public var official: String     // the keyword's Yiddish word
//       public var keyword: String      // the keyword's English word
//       public var position: TextPosition   // in the input text, of the variant's first scalar
//       public var message: String      // the verify/warning text, exactly as in W05_9_KeywordVariants.swift
//   }
//   public struct FormattedModeB {      // new stored property, defaulted in the public init:
//       public let keywordVariants: [KeywordVariant]   // in input order; init(text:changes:keywordVariants: = [])
//   }
//   extension ModeBFormatter {
//       public static func format(_ text: String, spellings: SpellingTable, keywords: KeywordTable)
//           throws(ModeBError) -> FormattedModeB
//   }
//
// `format(_:spellings:)` is unchanged (it rewrites every variant: locked W05 tests need that).
// `changes` of the new overload holds no `.spellingVariant` for a keyword variant.

import Testing
import GikhCore

@Suite struct W05_9_KeywordVariantsFmt {

    static func fmt(_ text: String) throws -> FormattedModeB {
        try ModeBFormatter.format(text, spellings: try KV.spellings(), keywords: try KV.keywords())
    }

    @Test func aNameSpelledAsAKeywordsVariantIsLeftAloneAndTheRestIsFormatted() throws {
        let input = try KV.fixture("code.gikh")
        let expected = try KV.fixture("code.expected")
        // Declaration (line 1), reference (4, 10), `false`'s variant (2, 10) unchanged; the
        // non-keyword variant (3, 11) rewritten; exact spelling (6), backticks (7), comment (8) and
        // string (9) as written; markers placed.
        expectBytes(try Self.fmt(input).text, expected, "code.gikh")
    }

    @Test func fmtIsIdempotentOnSuchAFile() throws {
        let input = try KV.fixture("code.gikh")
        let expected = try KV.fixture("code.expected")
        expectBytes(try Self.fmt(expected).text, expected, "fmt(expected)")
        expectBytes(try Self.fmt(try Self.fmt(input).text).text, try Self.fmt(input).text, "fmt(fmt(x))")
        #expect(try Self.fmt(expected).changes.isEmpty)
    }

    @Test func onlyTheNonKeywordVariantsAreChanges() throws {
        let input = try KV.fixture("code.gikh")
        let changes = try Self.fmt(input).changes
        func col(_ word: String, _ line: Int) throws -> Int {
            try #require(KV.column(of: word, line: line, in: input))
        }
        let expected = [
            "change(spellingVariant(\(fp(KV.valueVariant)), \(fp(KV.valueOfficial))) at \(fp(try position(line: 3, column: col(KV.valueVariant, 3), in: input))))",
            "change(spellingVariant(\(fp(KV.valueVariant)), \(fp(KV.valueOfficial))) at \(fp(try position(line: 11, column: col(KV.valueVariant, 11) , in: input))))",
        ]
        #expect(changes.map { fp($0) } == expected)
    }

    @Test func theKeywordVariantsAreListedWithTheirPositionsAndMessages() throws {
        let input = try KV.fixture("code.gikh")
        let found = try Self.fmt(input).keywordVariants
        func col(_ word: String, _ line: Int, _ n: Int = 0) throws -> Int {
            try #require(KV.column(of: word, line: line, occurrence: n, in: input))
        }
        let expected = [
            fpLine(1, try col(KV.initVariant, 1), KV.initMessage),
            fpLine(2, try col(KV.falseVariant, 2), KV.falseMessage),
            fpLine(4, try col(KV.initVariant, 4), KV.initMessage),
            fpLine(10, try col(KV.initVariant, 10), KV.initMessage),
            fpLine(10, try col(KV.falseVariant, 10), KV.falseMessage),
        ]
        #expect(found.map { fpLine($0.position.line, $0.position.column, $0.message) } == expected)
        #expect(found.map { $0.keyword } == ["init", "false", "init", "init", "false"])
        #expect(found.map { fp($0.official) } == [KV.initOfficial, KV.falseOfficial, KV.initOfficial, KV.initOfficial, KV.falseOfficial].map { fp($0) })
    }

    @Test func aFileWithoutKeywordVariantsListsNone() throws {
        let clean = try KV.fixture("verify-clean.gikh")
        let result = try Self.fmt(clean)
        #expect(result.keywordVariants.isEmpty)
        expectBytes(result.text, clean, "verify-clean.gikh is fmt form")
    }

    @Test func theFormattedFileStillRoundTripsByteForByte() throws {
        let formatted = try Self.fmt(try KV.fixture("code.gikh")).text
        let keywords = try KV.keywords()
        let modeC = try BToC.transpile(
            formatted, gikhPath: "/fixtures/kv.gikh",
            dictionaries: ModeCDictionaries(keywords: keywords, fallbacks: try W05.fallbacks()))
        expectBytes(try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords), formatted, "B→C→B of fmt output")
    }

    @Test func verifyOnTheFormattedFileReportsTheSameWordsFmtWarnedAbout() throws {
        let input = try KV.fixture("code.gikh")
        let result = try Self.fmt(input)
        let problems = try KV.verifier().verify(result.text, gikhPath: "code.gikh")
        // Positions in the output are in the output text (markers shift columns): compare words and messages.
        #expect(problems.map { $0.message } == result.keywordVariants.map { $0.message })
    }

    /// The position of `line`:`column` in `text` (scalars), from the scalars.
    private func position(line: Int, column: Int, in text: String) throws -> TextPosition {
        let all = Array(text.unicodeScalars)
        var l = 1, c = 1, utf8 = 0
        for (i, s) in all.enumerated() {
            if l == line && c == column { return pos(i, utf8, l, c) }
            utf8 += String(s).utf8.count
            if s == "\n" { l += 1; c = 1 } else { c += 1 }
        }
        throw W05Failure("no position \(line):\(column)")
    }
}
