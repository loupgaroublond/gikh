// W02.5: known spelling variants (pointing, ligatures, other recorded variants) rewrite to the
// official spelling; unknown words are left untouched.
// Plan: docs/w02-test-plan.md section 6. Lexicon: Tests/Fixtures/W02/words and /tiers.

import Testing
import GikhCore

/// The official spellings of the variant-bearing fixture entries.
enum Official {
    static let func_ = "\u{05E4}\u{05BF}ונקציע"
    static let time = "צ\u{05F2}\u{05B7}ט"
    static let week = "\u{05F0}\u{05D0}\u{05B8}ך"
}

/// The variant spellings recorded in the `words` fixture.
enum Variant {
    static let funcUnpointed = "פונקציע"
    static let timeTwoYuds = "צייט"
    static let timeTwoYudsPointed = "צי\u{05D9}\u{05B7}ט"
    static let timeLigature = "צ\u{05F2}ט"
    static let weekTwoVavs = "וו\u{05D0}\u{05B8}ך"
}

struct RewriteCase: Sendable, CustomTestStringConvertible {
    struct Item: Sendable {
        let variant: String
        let official: String
        let offset: Int
    }
    let note: String
    let input: String
    let output: String
    let rewrites: [Item]
    var testDescription: String { note }
}

struct UnchangedCase: Sendable, CustomTestStringConvertible {
    let note: String
    let input: String
    var testDescription: String { note }
}

@Suite struct W02_5_SpellingVariants {

    static let rewriteCases: [RewriteCase] = [
        RewriteCase(
            note: "unpointed word", input: Variant.funcUnpointed, output: Official.func_,
            rewrites: [.init(variant: Variant.funcUnpointed, official: Official.func_, offset: 0)]),
        RewriteCase(
            note: "two yuds, no point", input: Variant.timeTwoYuds, output: Official.time,
            rewrites: [.init(variant: Variant.timeTwoYuds, official: Official.time, offset: 0)]),
        RewriteCase(
            note: "two yuds with a point", input: Variant.timeTwoYudsPointed, output: Official.time,
            rewrites: [.init(variant: Variant.timeTwoYudsPointed, official: Official.time, offset: 0)]),
        RewriteCase(
            note: "ligature without the point", input: Variant.timeLigature, output: Official.time,
            rewrites: [.init(variant: Variant.timeLigature, official: Official.time, offset: 0)]),
        RewriteCase(
            note: "two vavs", input: Variant.weekTwoVavs, output: Official.week,
            rewrites: [.init(variant: Variant.weekTwoVavs, official: Official.week, offset: 0)]),
        RewriteCase(
            note: "after a leading gershayim", input: "״" + Variant.weekTwoVavs, output: "״" + Official.week,
            rewrites: [.init(variant: Variant.weekTwoVavs, official: Official.week, offset: 1)]),
        RewriteCase(
            note: "two words joined by a maqaf",
            input: Variant.funcUnpointed + "־" + Variant.timeTwoYuds,
            output: Official.func_ + "־" + Official.time,
            rewrites: [
                .init(variant: Variant.funcUnpointed, official: Official.func_, offset: 0),
                .init(variant: Variant.timeTwoYuds, official: Official.time, offset: 8),
            ]),
        RewriteCase(
            note: "underscore and a digit",
            input: Variant.timeTwoYuds + "_" + Variant.weekTwoVavs + "2",
            output: Official.time + "_" + Official.week + "2",
            rewrites: [
                .init(variant: Variant.timeTwoYuds, official: Official.time, offset: 0),
                .init(variant: Variant.weekTwoVavs, official: Official.week, offset: 5),
            ]),
        // Beyond the plan's list.
        RewriteCase(
            note: "the same variant twice",
            input: Variant.timeTwoYuds + "־" + Variant.timeTwoYuds,
            output: Official.time + "־" + Official.time,
            rewrites: [
                .init(variant: Variant.timeTwoYuds, official: Official.time, offset: 0),
                .init(variant: Variant.timeTwoYuds, official: Official.time, offset: 5),
            ]),
        RewriteCase(
            note: "Latin text, spaces and punctuation around the word",
            input: "foo, " + Variant.timeTwoYuds + "!",
            output: "foo, " + Official.time + "!",
            rewrites: [.init(variant: Variant.timeTwoYuds, official: Official.time, offset: 5)]),
        RewriteCase(
            note: "a variant next to an unknown word",
            input: "אבג־" + Variant.funcUnpointed,
            output: "אבג־" + Official.func_,
            rewrites: [.init(variant: Variant.funcUnpointed, official: Official.func_, offset: 4)]),
        RewriteCase(
            note: "a variant after digits",
            input: "7" + Variant.timeTwoYuds,
            output: "7" + Official.time,
            rewrites: [.init(variant: Variant.timeTwoYuds, official: Official.time, offset: 1)]),
        RewriteCase(
            note: "a variant after a pointed word (offsets count scalars)",
            input: Official.week + "־" + Variant.timeTwoYuds,
            output: Official.week + "־" + Official.time,
            rewrites: [.init(variant: Variant.timeTwoYuds, official: Official.time, offset: 5)]),
    ]

    @Test("known variants are rewritten to the official spelling", arguments: rewriteCases)
    func rewritesKnownVariants(_ c: RewriteCase) throws {
        let rewriter = VariantRewriter(lexicon: try W02.lexicon("words"))
        let result = rewriter.rewrite(c.input)
        expectScalars(result.text, c.output, c.note)
        let expected = c.rewrites.map {
            VariantRewrite(variant: $0.variant, official: $0.official, scalarOffset: $0.offset)
        }
        #expect(result.rewrites.map { fp($0) } == expected.map { fp($0) }, "\(c.note)")
        // Rewriting the result changes nothing more.
        let again = rewriter.rewrite(result.text)
        expectScalars(again.text, result.text, "second pass: \(c.note)")
        #expect(again.rewrites.isEmpty, "second pass: \(c.note)")
    }

    static let unchangedCases: [UnchangedCase] = [
        UnchangedCase(note: "unknown word", input: "אבג"),
        UnchangedCase(note: "variant plus a suffix: whole words only", input: Variant.funcUnpointed + "ס"),
        UnchangedCase(note: "variant with a prefix", input: "ס" + Variant.timeTwoYuds),
        UnchangedCase(note: "official spelling itself (func)", input: Official.func_),
        UnchangedCase(note: "official spelling itself (time)", input: Official.time),
        UnchangedCase(note: "official spelling itself (week)", input: Official.week),
        UnchangedCase(note: "a candidate's alternative", input: "געשע\u{05E4}\u{05BF}ט"),
        UnchangedCase(note: "Latin func", input: "func"),
        UnchangedCase(note: "digits", input: "123"),
        UnchangedCase(note: "underscore", input: "_"),
        UnchangedCase(note: "empty", input: ""),
        UnchangedCase(note: "unknown word in presentation form: the rewriter does not normalize", input: "\u{FB2E}בג"),
        UnchangedCase(note: "unknown word, marks out of order: the rewriter does not normalize", input: "\u{05E9}\u{05C2}\u{05BC}אב"),
        UnchangedCase(note: "two known words fused into one word", input: Variant.funcUnpointed + Variant.timeTwoYuds),
        UnchangedCase(note: "a word of the lexicon that is neither official nor variant", input: "דאטן־זיצונג"),
        UnchangedCase(note: "acronym word", input: "ור״ל"),
    ]

    @Test("everything else is left untouched", arguments: unchangedCases)
    func leavesEverythingElseUntouched(_ c: UnchangedCase) throws {
        let rewriter = VariantRewriter(lexicon: try W02.lexicon("words"))
        let result = rewriter.rewrite(c.input)
        expectScalars(result.text, c.input, c.note)
        #expect(result.rewrites.isEmpty, "\(c.note): \(result.rewrites.map { fp($0) })")
    }

    // MARK: Entries dropped by tier precedence do not contribute variants

    @Test func variantsOfDroppedSuggestedEntriesAreNotUsed() throws {
        let rewriter = VariantRewriter(lexicon: try W02.lexicon("tiers"))
        // tiers/suggested.yaml line 9 (dropped) lists the variant זיצונג.
        let result = rewriter.rewrite("זיצונג")
        expectScalars(result.text, "זיצונג", "dropped entry's variant")
        #expect(result.rewrites.isEmpty)
    }

    @Test func variantsOfSurvivingEntriesAreUsedAndDroppedYiddishIsNot() throws {
        let rewriter = VariantRewriter(lexicon: try W02.lexicon("tiers"))
        // Canonical line 6 records צייט as a variant of the official spelling; the dropped
        // suggested entry that used צייט as its own yiddish does not change that.
        let result = rewriter.rewrite("צייט")
        expectScalars(result.text, Official.time, "canonical variant wins")
        #expect(
            result.rewrites.map { fp($0) }
                == [fp(VariantRewrite(variant: "צייט", official: Official.time, scalarOffset: 0))])
    }

    @Test func aLexiconWithoutVariantsRewritesNothing() throws {
        let canonical = SourceText(text: W02.tierText(.canonical, ["{yiddish: דאטן, english: data, note: n}"]), file: "c.yaml")
        let lexicon = try Lexicon.load(canonical: canonical, suggested: W02.emptyTier(.suggested))
        let result = VariantRewriter(lexicon: lexicon).rewrite("דאטן־" + Variant.timeTwoYuds)
        expectScalars(result.text, "דאטן־" + Variant.timeTwoYuds)
        #expect(result.rewrites.isEmpty)
    }

    @Test func variantsOfSurvivingSuggestedEntriesAreUsed() throws {
        let canonical = SourceText(text: W02.tierText(.canonical, ["{yiddish: דאטן, english: data, note: n}"]), file: "c.yaml")
        let suggested = SourceText(
            text: W02.tierText(.suggested, ["{yiddish: זיצונג, english: session, note: n, variants: [זיצנג]}"]),
            file: "s.yaml")
        let lexicon = try Lexicon.load(canonical: canonical, suggested: suggested)
        let result = VariantRewriter(lexicon: lexicon).rewrite("זיצנג")
        expectScalars(result.text, "זיצונג")
        #expect(result.rewrites.map { fp($0) } == [fp(VariantRewrite(variant: "זיצנג", official: "זיצונג", scalarOffset: 0))])
    }
}
