// W06.10: a project lexicon whose words become one word after respelling is refused (task 0102,
// D-0054; review evidence/W06/review-2.md R2). This file holds the fixture guards, which compile
// and pass today: the lexicon loader accepts every fixture lexicon, so the refusal must come from a
// new check. The tests of that check need a declaration that does not exist yet and are held in
// Tests/Fixtures/W06/merges/held/W06_10_LexiconMergesCheck.swift.txt (assumed API there and in
// evidence/W06/0101-tests-report.md).
//
// Fixtures: Tests/Fixtures/W06/merges (own tables):
//  * table/: keywords func, let; make = מאַכן with the variant מאכן; count = צאָל with צאל.
//  * lexicon-merged/: make = מאכן and produce = מאַכן (two ordinary entries that the table makes
//    one word), count = צאל.
//  * lexicon-clean/: set twice with two senses (one word, legal), from and of sharing פון (legal),
//    make = מאכן alone, count = צאל (respelled, merging with nothing).
// The keyword case (the reviewer's initCount/createCount: create = שאפן is respelled onto init's
// שאַפֿן) uses the locked fixture Tests/Fixtures/W06/keyword-variants (read only, through KV7).

import Foundation
import Testing
import GikhCore

/// Helpers of the W06_10_ suites.
enum LM {
    static let root = "merges"

    static let makeWord = "\u{05DE}\u{05D0}\u{05B7}\u{05DB}\u{05DF}"
    static let makeVariant = "\u{05DE}\u{05D0}\u{05DB}\u{05DF}"

    static func load(_ directory: String) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W06.rawText("\(root)/\(directory)/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W06.rawText("\(root)/\(directory)/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W06.rawText("\(root)/\(directory)/candidates.yaml"), file: "candidates.yaml"))
    }

    static func spellings() throws -> SpellingTable { SpellingTable.generate(from: try load("table")) }

    /// `file:line yiddish = english (sense)` of each entry, strings by scalars.
    static func describe(_ lexicon: Lexicon) -> [String] {
        lexicon.entries.map { "\($0.location) \(W06.fp($0.yiddish)) = \($0.english ?? "-")" + ($0.sense.map { " (\($0))" } ?? "") }
    }
}

@Suite struct W06_10_LexiconMerges {

    @Test func theTableRespellsMakesVariantOntoItsWord() throws {
        let rows = try LM.spellings().rows.map { W06.fp($0.variant) + "->" + W06.fp($0.official) }
        #expect(rows.first == W06.fp(LM.makeVariant) + "->" + W06.fp(LM.makeWord), "\(rows)")
        #expect(rows.count == 2)
    }

    @Test func theLoaderAcceptsTheMergingLexiconsAsWritten() throws {
        // The words differ as written, so the loader's rules (one entry per spelling, one per sense)
        // pass: the merge appears only after respelling, which is what D-0054 adds.
        W06.expectLines(
            LM.describe(try LM.load("lexicon-merged")).suffix(3),
            [
                "suggested.yaml:4 \(W06.fp(LM.makeVariant)) = make",
                "suggested.yaml:5 \(W06.fp(LM.makeWord)) = produce",
                "suggested.yaml:6 \(W06.fp("\u{05E6}\u{05D0}\u{05DC}")) = count",
            ], "lexicon-merged")
        let kv = try KV7.wordsLexicon()
        #expect(kv.entries.contains { $0.english == "create" } && kv.entries.contains { $0.english == "init" })
    }

    @Test func theLoaderAcceptsTheCleanLexicon() throws {
        W06.expectLines(
            LM.describe(try LM.load("lexicon-clean")).suffix(6),
            [
                "suggested.yaml:4 \(W06.fp("שטעל")) = set (assign)",
                "suggested.yaml:5 \(W06.fp("שטעל")) = set (collection)",
                "suggested.yaml:6 \(W06.fp("פון")) = from",
                "suggested.yaml:7 \(W06.fp("פון")) = of",
                "suggested.yaml:8 \(W06.fp(LM.makeVariant)) = make",
                "suggested.yaml:9 \(W06.fp("\u{05E6}\u{05D0}\u{05DC}")) = count",
            ], "lexicon-clean")
    }
}
