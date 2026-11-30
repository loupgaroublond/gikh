// W08.2: `gikh lexicon --suggest` fills missing words with suggested entries and candidates, and
// never touches canonical (TL §5.4). Plan: docs/w08-test-plan.md section 3.1.
// Fixtures: Tests/Fixtures/W08/lexicon/suggest.

import Foundation
import Testing
import GikhCore

@Suite struct W08_2_Suggest {

    static let canonicalSHA256 = "1657b762f503d45eb912ab502d40c1e6c0b1dfcf941f05623b3b628452f160c2"

    static func plan() throws -> SuggestionPlan {
        let words = ScanWords.words(inScanYAML: try W08.text("lexicon/suggest/scan.yaml"))
        return try LexiconSuggester.plan(
            words: words,
            canonical: try W08.source("lexicon/suggest/lexicon/canonical.yaml"),
            suggested: try W08.source("lexicon/suggest/lexicon/suggested.yaml"),
            candidates: try W08.source("lexicon/suggest/lexicon/candidates.yaml"),
            commonWords: try CommonWords.load(try W08.source("lexicon/suggest/common-words.yaml")))
    }

    @Test func theSuggestedTextIsTheExpectedFile() throws {
        let plan = try Self.plan()
        let suggested = try #require(plan.suggestedText)
        expectTextBytes(suggested, try W08.text("lexicon/suggest/expected-suggested.yaml"), "suggested")
    }

    @Test func theCandidatesTextIsTheExpectedFile() throws {
        let plan = try Self.plan()
        let candidates = try #require(plan.candidatesText)
        expectTextBytes(candidates, try W08.text("lexicon/suggest/expected-candidates.yaml"), "candidates")
    }

    @Test func theOutcomeLinesAndTheSummaryAreTheExpectedOutput() throws {
        let plan = try Self.plan()
        let output = (plan.outcomes.map(\.line) + [plan.summary]).joined(separator: "\n") + "\n"
        expectTextBytes(output, try W08.text("lexicon/suggest/expected-output.txt"), "output")
    }

    @Test func theOutcomesAreTheTypedValues() throws {
        let plan = try Self.plan()
        #expect(
            plan.outcomes == [
                .suggested(english: "encode", yiddish: "קאדירן", candidates: 2),
                .suggested(english: "file", yiddish: "טעקע", candidates: 1),
                .known(english: "string"),
                .noProposal(english: "with"),
            ])
    }

    @Test func canonicalIsByteIdenticalAndThePlanHasNoCanonicalMember() throws {
        let before = try W08.data("lexicon/suggest/lexicon/canonical.yaml")
        #expect(W08.sha256Hex(before) == Self.canonicalSHA256)
        let plan = try Self.plan()
        let after = try W08.data("lexicon/suggest/lexicon/canonical.yaml")
        #expect(W08.sha256Hex(after) == Self.canonicalSHA256)
        #expect(before == after)
        let labels = Mirror(reflecting: plan).children.compactMap(\.label)
        #expect(Set(labels) == ["outcomes", "suggestedText", "candidatesText"])
        #expect(!labels.contains { $0.lowercased().contains("canonical") })
    }

    @Test func theNewTiersLoadWithFourEntriesThreeCandidatesAndNoConflict() throws {
        let plan = try Self.plan()
        let lexicon = try Lexicon.load(
            canonical: try W08.source("lexicon/suggest/lexicon/canonical.yaml"),
            suggested: SourceText(text: try #require(plan.suggestedText), file: "suggested.yaml"),
            candidates: SourceText(text: try #require(plan.candidatesText), file: "candidates.yaml"))
        #expect(lexicon.entries.count == 4)
        #expect(lexicon.candidates.count == 3)
        #expect(lexicon.conflicts.isEmpty)
    }

    @Test func aSecondRunOnTheNewTiersKnowsEveryWordAndWritesNothing() throws {
        let first = try Self.plan()
        let words = ScanWords.words(inScanYAML: try W08.text("lexicon/suggest/scan.yaml"))
        let second = try LexiconSuggester.plan(
            words: words,
            canonical: try W08.source("lexicon/suggest/lexicon/canonical.yaml"),
            suggested: SourceText(text: try #require(first.suggestedText), file: "suggested.yaml"),
            candidates: SourceText(text: try #require(first.candidatesText), file: "candidates.yaml"),
            commonWords: try CommonWords.load(try W08.source("lexicon/suggest/common-words.yaml")))
        #expect(
            second.outcomes == [
                .known(english: "encode"), .known(english: "file"), .known(english: "string"),
                .noProposal(english: "with"),
            ])
        #expect(second.suggestedText == nil)
        #expect(second.candidatesText == nil)
    }

    @Test func theSummaryCountsTheOutcomes() throws {
        expectTextBytes(
            try Self.plan().summary, "2 suggested, 3 candidates, 1 known, 1 without a proposal", "summary")
    }
}
