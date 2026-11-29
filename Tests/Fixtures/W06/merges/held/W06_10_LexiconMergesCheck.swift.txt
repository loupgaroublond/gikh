// W06.10 (the check): a project lexicon whose words become one word after respelling is refused
// (task 0102, D-0054).
// HELD BACK: needs the declarations below, which do not exist yet. To be added as
// Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift once they do (it uses `LM` from
// W06_10_LexiconMerges.swift, `KV7` from W06_7_KeywordVariants.swift and `CP` from
// W06_9_Compounds.swift).
//
// Assumed declarations (GikhCore, public; nothing existing changes):
//
//   /// Two entries of one lexicon whose words differ as written but are the same word once every
//   /// recorded variant is in official spelling (D-0054).
//   public struct RespellingMerge: Hashable, Sendable {
//       /// The word both end as (official spelling).
//       public var official: String
//       /// The earlier entry, in `Lexicon.entries` order, and the later one.
//       public var first: EntryReference
//       public var second: EntryReference
//       public init(official: String, first: EntryReference, second: EntryReference)
//       /// `two entries are both written '<official>' after respelling: <second>; earlier: <first>`,
//       /// each entry written `<file>:<line> [<tier>] <yiddish> = <english>`, plus ` (sense: <sense>)`
//       /// when it has one (the shape of `gikh lexicon`'s variantConflict line).
//       public var message: String
//   }
//   extension LexiconCheck {
//       /// For each entry `e` of `lexicon.entries`, in order: if an earlier entry's word, respelled,
//       /// equals `e`'s word respelled (exact scalars) while the two words differ as written (exact
//       /// scalars), one merge with the first such earlier entry. "Respelled" is what `fmt` without
//       /// the keyword exception makes of the word (`Orthography.normalize`, then every recorded
//       /// variant of `spellings` in official spelling). Entries with the same word as written
//       /// (two senses, two English words) are never a merge. Candidates are not checked.
//       public static func respellingMerges(in lexicon: Lexicon, spellings: SpellingTable) -> [RespellingMerge]
//   }
//
// The command line (`gikh to-yiddish`, `gikh to-english`, `gikh to-hybrid` when it loads a lexicon)
// calls it right after loading the lexicon, with SpellingTable.compiled, before reading any input:
// each merge is printed as `<second.location>: error: <message>` and the command exits 1 with no
// output written. Not a new GikhError or ABError case: GikhError is switched exhaustively by the
// locked W02Support.swift `fp(_: GikhError)`, and the locked W06_7 tests must keep using the
// keyword-variants lexicon (which merges) through AToB/BToA, so the check is not inside them.

import Testing
import GikhCore

@Suite struct W06_10_LexiconMergesCheck {

    static func ref(_ tier: Tier, _ file: String, _ line: Int, _ yiddish: String, _ english: String) -> EntryReference {
        EntryReference(tier: tier, location: SourceLocation(file: file, line: line), yiddish: yiddish, english: english, sense: nil)
    }

    static func render(_ merges: [RespellingMerge]) -> [String] {
        merges.map { m in
            func r(_ e: EntryReference) -> String {
                "\(e.tier.rawValue) \(e.location) \(W06.fp(e.yiddish)) \(e.english ?? "-") \(e.sense ?? "-")"
            }
            return "\(W06.fp(m.official)): \(r(m.first)) + \(r(m.second))"
        }
    }

    static func describe(_ e: EntryReference) -> String {
        "\(e.location) [\(e.tier.rawValue)] \(e.yiddish) = \(e.english ?? "")" + (e.sense.map { " (sense: \($0))" } ?? "")
    }

    // MARK: Merges

    /// The reviewer's R2 shape: create = שאפן is respelled onto init's שאַפֿן (initCount and
    /// createCount would both be written שאַפֿן־צאָל); likewise wrong/false, nothing/nil, and
    /// none = גאָרנישט, nil's word, which nothing = גארנישט also becomes.
    @Test func theKeywordVariantsLexiconHasFourMerges() throws {
        let merges = LexiconCheck.respellingMerges(in: try KV7.wordsLexicon(), spellings: try KV7.spellings())
        let expected = [
            RespellingMerge(
                official: KV7.initWord, first: Self.ref(.canonical, "canonical.yaml", 11, KV7.initWord, "init"),
                second: Self.ref(.suggested, "suggested.yaml", 4, KV7.initVariant, "create")),
            RespellingMerge(
                official: KV7.falseWord, first: Self.ref(.canonical, "canonical.yaml", 12, KV7.falseWord, "false"),
                second: Self.ref(.suggested, "suggested.yaml", 5, KV7.falseVariant, "wrong")),
            RespellingMerge(
                official: KV7.nilWord, first: Self.ref(.canonical, "canonical.yaml", 13, KV7.nilWord, "nil"),
                second: Self.ref(.suggested, "suggested.yaml", 6, KV7.nilVariant, "nothing")),
            RespellingMerge(
                official: KV7.nilWord, first: Self.ref(.suggested, "suggested.yaml", 6, KV7.nilVariant, "nothing"),
                second: Self.ref(.suggested, "suggested.yaml", 7, KV7.nilWord, "none")),
        ]
        W06.expectLines(Self.render(merges), Self.render(expected), "keyword-variants lexicon")
    }

    @Test func twoOrdinaryEntriesThatBecomeOneWordAreAMerge() throws {
        let merges = LexiconCheck.respellingMerges(in: try LM.load("lexicon-merged"), spellings: try LM.spellings())
        let expected = [
            RespellingMerge(
                official: LM.makeWord, first: Self.ref(.suggested, "suggested.yaml", 4, LM.makeVariant, "make"),
                second: Self.ref(.suggested, "suggested.yaml", 5, LM.makeWord, "produce"))
        ]
        W06.expectLines(Self.render(merges), Self.render(expected), "lexicon-merged")
    }

    @Test func theMessageNamesBothEntries() throws {
        let merges = LexiconCheck.respellingMerges(in: try LM.load("lexicon-merged"), spellings: try LM.spellings())
        W06.expectLines(
            merges.map(\.message),
            [
                "two entries are both written '\(LM.makeWord)' after respelling: suggested.yaml:5 [suggested] \(LM.makeWord) = produce; "
                    + "earlier: suggested.yaml:4 [suggested] \(LM.makeVariant) = make"
            ], "message")
        let m = RespellingMerge(
            official: "x", first: EntryReference(tier: .canonical, location: SourceLocation(file: "a.yaml", line: 3), yiddish: "y", english: "set", sense: "assign"),
            second: Self.ref(.suggested, "b.yaml", 9, "z", "put"))
        W06.expectBytes(
            m.message,
            "two entries are both written 'x' after respelling: b.yaml:9 [suggested] z = put; earlier: a.yaml:3 [canonical] y = set (sense: assign)",
            "message with a sense")
    }

    // MARK: Guards

    @Test func aLexiconWhoseRespellingMergesNothingIsAccepted() throws {
        // Two senses of one word, two English words sharing one word, and respelled words that
        // meet no other entry.
        #expect(LexiconCheck.respellingMerges(in: try LM.load("lexicon-clean"), spellings: try LM.spellings()).isEmpty)
    }

    @Test func otherFixtureLexiconsMergeNothing() throws {
        #expect(LexiconCheck.respellingMerges(in: try CP.words(), spellings: try CP.spellings()).isEmpty, "compounds")
        #expect(LexiconCheck.respellingMerges(in: try KV7.tableLexicon(), spellings: try KV7.spellings()).isEmpty, "kv table")
        #expect(LexiconCheck.respellingMerges(in: try KV7.wordsLexicon(), spellings: .none).isEmpty, "no spelling table")
    }
}
