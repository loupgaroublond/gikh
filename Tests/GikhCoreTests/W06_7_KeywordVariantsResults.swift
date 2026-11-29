// W06.7 (results half): A→B and B→A report keyword variants as `gikh fmt` and `verify` do
// (task 0089, D-0051 items 2 and 3).
// HELD BACK: needs the declarations below, which do not exist yet. To be added as
// Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift once they do (it uses `KV7` from
// W06_7_KeywordVariants.swift and the fixtures under Tests/Fixtures/W06/keyword-variants).
//
// Assumed declarations (GikhCore, public; no existing signature changes):
//
//   public struct AToBResult {
//       /// The keyword variants in `text` (D-0051 item 2): exactly
//       /// `ModeBFormatter.format(text, spellings: dictionaries.spellings, keywords: dictionaries.keywords).keywordVariants`,
//       /// so positions are in the Mode B output, where `verify` reports them.
//       public let keywordVariants: [KeywordVariant]
//       public init(text: String, warnings: [ABWarning], untranslatedWords: [String],
//                   projectAdditions: [DictionaryEntry], keywordVariants: [KeywordVariant] = [])
//   }
//   public struct BToAResult {
//       /// The keyword variants of step 1's keyword-aware fmt (D-0051 item 3), positions in the
//       /// Mode B input; each such word was read as a name.
//       public let keywordVariants: [KeywordVariant]
//       public init(text: String, warnings: [ABWarning], keywordVariants: [KeywordVariant] = [])
//   }
//
// A new `ABWarning.Kind` case is not possible: the locked W06Support.swift `fp(_: ABWarning.Kind)`
// switches over the kinds with no default. The command line prints each variant as
// `<file>:<line>:<column>: warning: <message>` (as `gikh fmt` does).

import Testing
import GikhCore

@Suite struct W06_7_KeywordVariantsResults {

    static func message(_ variant: String, _ official: String, _ keyword: String) -> String {
        "\"\(variant)\" is a spelling variant of the keyword \"\(official)\" (\(keyword)); write it as \"\(official)\" if the keyword is meant, or in backticks if it is a name"
    }

    /// line:column keyword | message, one per variant.
    static func render(_ variants: [KeywordVariant]) -> [String] {
        variants.map { "\($0.position.line):\($0.position.column) \($0.keyword) \(W06.fp($0.variant)) \(W06.fp($0.official)) | \($0.message)" }
    }

    static func row(_ line: Int, _ column: Int, _ keyword: String, _ variant: String, _ official: String) -> String {
        "\(line):\(column) \(keyword) \(W06.fp(variant)) \(W06.fp(official)) | \(message(variant, official, keyword))"
    }

    static let variantNamesRows = [
        row(1, 11, "init", KV7.initVariant, KV7.initWord),
        row(4, 7, "false", KV7.falseVariant, KV7.falseWord),
        row(4, 14, "init", KV7.initVariant, KV7.initWord),
        row(5, 7, "nil", KV7.nilVariant, KV7.nilWord),
        row(5, 17, "false", KV7.falseVariant, KV7.falseWord),
    ]

    @Test func bToAReportsEveryKeywordVariantItReadAsAName() throws {
        let a = try KV7.bToA(try KV7.modeB("variant-names.gikh"), try KV7.table())
        W06.expectLines(Self.render(a.keywordVariants), Self.variantNamesRows, "variant-names (table words)")
    }

    @Test func bToAReportsThemAlsoWhenALexiconWordReadsThem() throws {
        let a = try KV7.bToA(try KV7.modeB("variant-names.gikh"), try KV7.words())
        W06.expectLines(Self.render(a.keywordVariants), Self.variantNamesRows, "variant-names (lexicon words)")
    }

    @Test func bToAReportsThemWhenADictionaryEntryReadsThem() throws {
        let a = try KV7.bToA(
            try KV7.modeB("yiddish-name.gikh.expected"), try KV7.table(project: [try KV7.buildEntry()]))
        W06.expectLines(
            Self.render(a.keywordVariants),
            [Self.row(1, 11, "init", KV7.initVariant, KV7.initWord), Self.row(4, 3, "init", KV7.initVariant, KV7.initWord)],
            "yiddish-name with the entry")
    }

    @Test func aToBReportsAKeptNameThatIsAKeywordsVariant() throws {
        let r = try KV7.aToB("yiddish-name", try KV7.table())
        W06.expectLines(
            Self.render(r.keywordVariants),
            [Self.row(1, 11, "init", KV7.initVariant, KV7.initWord), Self.row(4, 3, "init", KV7.initVariant, KV7.initWord)],
            "yiddish-name")
    }

    @Test func aToBAndBToAReportNoneWhereNoVariantIsLeft() throws {
        let cases: [(String, ABDictionaries)] = [
            ("names", try KV7.words()), ("entry", try KV7.words(project: [try KV7.buildEntry()])),
            ("respelling", try KV7.words(project: [try KV7.totalEntry()])),
            ("operators", try KV7.words(project: [try W06_8_Operators.loadEntry()])),
        ]
        for (name, d) in cases {
            let b = try KV7.aToB(name, d)
            #expect(b.keywordVariants.isEmpty, "\(name): A→B \(Self.render(b.keywordVariants))")
            let a = try KV7.bToA(b.text, d)
            #expect(a.keywordVariants.isEmpty, "\(name): B→A \(Self.render(a.keywordVariants))")
        }
    }
}
