// W02.14 (task 0029, review finding S6): lexicon word lookups compare Unicode scalars, not
// Swift `String` equality. A spelling that is only canonically equivalent to a stored word (a
// presentation form such as U+FB2E, or the same marks in another order) does NOT match: the
// caller must normalize first (`Orthography.normalize`). The stored form matches.
//
// Lookups of a `Lexicon` that take Yiddish text: `containsWord(_:)`, `entries(yiddish:)` and
// `officialSpelling(ofVariant:)`. (`entries(english:)` takes ASCII only.) `NameMap` lookups are
// outside this suite: their doc comment says signature equality is `String` equality.

import Testing
import GikhCore

@Suite struct W02_14_ScalarExactLookup {

    // Stored forms (see docs/lexicon-format.md 2.1) and their canonically equivalent spellings.
    /// (note, stored word, canonically equivalent but different spelling)
    struct Pair: Sendable, CustomTestStringConvertible {
        let note: String
        let stored: [UInt32]
        let equivalent: [UInt32]
        var testDescription: String { note }
    }

    static let pairs: [Pair] = [
        Pair(note: "alef with patah, U+FB2E", stored: [0x05D0, 0x05B7, 0x05D1], equivalent: [0xFB2E, 0x05D1]),
        Pair(note: "alef with qamats, U+FB2F", stored: [0x05D0, 0x05B8, 0x05D1], equivalent: [0xFB2F, 0x05D1]),
        Pair(note: "pe with rafe, U+FB4E, inside a word", stored: [0x05D3, 0x05E4, 0x05BF, 0x05D0], equivalent: [0x05D3, 0xFB4E, 0x05D0]),
        Pair(note: "tav with dagesh, U+FB4A, at the end", stored: [0x05D0, 0x05EA, 0x05BC], equivalent: [0x05D0, 0xFB4A]),
        Pair(note: "pe with dagesh, U+FB44", stored: [0x05E4, 0x05BC, 0x05D1], equivalent: [0xFB44, 0x05D1]),
        Pair(note: "kaf with dagesh, U+FB3B", stored: [0x05DB, 0x05BC, 0x05D1], equivalent: [0xFB3B, 0x05D1]),
        Pair(note: "sin, U+FB2B", stored: [0x05E9, 0x05C2, 0x05D1], equivalent: [0xFB2B, 0x05D1]),
        Pair(note: "yiddish yod yod with patah, U+FB1F", stored: [0x05F2, 0x05B7, 0x05D1], equivalent: [0xFB1F, 0x05D1]),
        Pair(note: "a word of two presentation forms", stored: [0x05D0, 0x05B7, 0x05D0, 0x05B8], equivalent: [0xFB2E, 0xFB2F]),
    ]

    private static func lexicon(_ words: [[UInt32]], variants: [[[UInt32]]] = []) throws(GikhError) -> Lexicon {
        var lines: [String] = []
        for (i, word) in words.enumerated() {
            let english = ["data", "name", "base", "only", "stack", "user", "point", "empty", "net", "set"][i % 10]
            var line = "{yiddish: \"\(str(word))\", english: \(english), note: placeholder"
            if i < variants.count, !variants[i].isEmpty {
                line += ", variants: [" + variants[i].map { "\"\(str($0))\"" }.joined(separator: ", ") + "]"
            }
            lines.append(line + "}")
        }
        return try W02.load(.canonical, W02.tierText(.canonical, lines))
    }

    // MARK: containsWord

    @Test("containsWord matches the stored form and not an equivalent spelling", arguments: pairs)
    func containsWord(_ p: Pair) throws {
        let lexicon = try Self.lexicon([p.stored])
        #expect(lexicon.containsWord(str(p.stored)), "the stored form must match")
        #expect(!lexicon.containsWord(str(p.equivalent)), "an equivalent spelling must not match")
        #expect(lexicon.containsWord(Orthography.normalize(str(p.equivalent))), "normalized by the caller, it matches")
    }

    @Test("containsWord does not match an equivalent spelling of a suggested entry", arguments: pairs)
    func containsWordInSuggested(_ p: Pair) throws {
        let lexicon = try W02.load(
            .suggested, W02.tierText(.suggested, ["{yiddish: \"\(str(p.stored))\", english: data, note: placeholder}"]))
        #expect(lexicon.containsWord(str(p.stored)))
        #expect(!lexicon.containsWord(str(p.equivalent)))
    }

    // MARK: entries(yiddish:)

    @Test("entries(yiddish:) matches the stored form and not an equivalent spelling", arguments: pairs)
    func entriesByYiddish(_ p: Pair) throws {
        let lexicon = try Self.lexicon([p.stored])
        #expect(lexicon.entries(yiddish: str(p.stored)).count == 1)
        #expect(lexicon.entries(yiddish: str(p.equivalent)).isEmpty)
        #expect(lexicon.entries(yiddish: Orthography.normalize(str(p.equivalent))).count == 1)
    }

    @Test func entriesByYiddishReturnsEveryEntryOfTheStoredForm() throws {
        let word: [UInt32] = [0x05D0, 0x05B7, 0x05D1]
        // Two entries with one Yiddish and two senses.
        let two = try W02.load(
            .canonical,
            W02.tierText(.canonical, [
                "{yiddish: \"\(str(word))\", english: from, note: placeholder}",
                "{yiddish: \"\(str(word))\", english: of, note: placeholder}",
            ]))
        #expect(two.entries(yiddish: str(word)).count == 2)
        #expect(two.entries(yiddish: str([0xFB2E, 0x05D1])).isEmpty)
    }

    // MARK: officialSpelling(ofVariant:)

    @Test("officialSpelling(ofVariant:) does not match a presentation form of a variant", arguments: pairs)
    func variantPresentationForm(_ p: Pair) throws {
        // The variant is the pair's stored form; the entry's own word is a different placeholder.
        let official: [UInt32] = [0x05D3, 0x05D0, 0x05D8, 0x05DF]
        let lexicon = try Self.lexicon([official], variants: [[p.stored]])
        expectScalars(try #require(lexicon.officialSpelling(ofVariant: str(p.stored))), official)
        #expect(lexicon.officialSpelling(ofVariant: str(p.equivalent)) == nil)
        expectScalars(
            try #require(lexicon.officialSpelling(ofVariant: Orthography.normalize(str(p.equivalent)))), official)
    }

    @Test("officialSpelling(ofVariant:) does not match the same marks in another order", arguments: [
        // shin, dagesh, sin dot (stored order: by combining class) against shin, sin dot, dagesh
        Pair(note: "shin with dagesh and sin dot", stored: [0x05E9, 0x05BC, 0x05C2], equivalent: [0x05E9, 0x05C2, 0x05BC]),
        Pair(note: "shin with dagesh and shin dot", stored: [0x05E9, 0x05BC, 0x05C1], equivalent: [0x05E9, 0x05C1, 0x05BC]),
        Pair(note: "alef with rafe and patah", stored: [0x05D0, 0x05B7, 0x05BF], equivalent: [0x05D0, 0x05BF, 0x05B7]),
        Pair(note: "reordering inside a longer variant", stored: [0x05D1, 0x05E9, 0x05BC, 0x05C2, 0x05D2], equivalent: [0x05D1, 0x05E9, 0x05C2, 0x05BC, 0x05D2]),
    ])
    func variantMarkOrder(_ p: Pair) throws {
        // Sanity: the two spellings are canonically equivalent, so Swift's `==` alone would match.
        #expect(str(p.stored) == str(p.equivalent), "the pair must be canonically equivalent")
        expectScalars(Orthography.normalize(str(p.equivalent)), p.stored, "normalizing the reordered spelling gives the stored one")
        let official: [UInt32] = [0x05D3, 0x05D0, 0x05D8, 0x05DF]
        let lexicon = try Self.lexicon([official], variants: [[p.stored]])
        expectScalars(try #require(lexicon.officialSpelling(ofVariant: str(p.stored))), official)
        #expect(lexicon.officialSpelling(ofVariant: str(p.equivalent)) == nil, "reordered marks must not match")
        expectScalars(
            try #require(lexicon.officialSpelling(ofVariant: Orthography.normalize(str(p.equivalent)))), official)
    }

    // MARK: Unaffected lookups

    @Test func lookupsOfAbsentAndEmptyWordsStayFalse() throws {
        let lexicon = try Self.lexicon([[0x05D0, 0x05B7, 0x05D1]])
        #expect(!lexicon.containsWord(""))
        #expect(!lexicon.containsWord(str(0x05D0, 0x05B7)))
        #expect(!lexicon.containsWord(str(0x05D0, 0x05B7, 0x05D1, 0x05D1)))
        #expect(lexicon.entries(yiddish: "").isEmpty)
        #expect(lexicon.officialSpelling(ofVariant: "") == nil)
    }

    @Test func unpointedLookupDoesNotMatchAPointedWord() throws {
        let lexicon = try Self.lexicon([[0x05D0, 0x05B7, 0x05D1]])
        #expect(!lexicon.containsWord(str(0x05D0, 0x05D1)))
    }
}
