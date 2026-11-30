// W08.2: dictionary 4, the common-words list, loads and validates (TL §5.4.1).
// Plan: docs/w08-test-plan.md section 3.1. Fixtures: Tests/Fixtures/W08/lexicon/suggest.

import Foundation
import Testing
import GikhCore

@Suite struct W08_2_CommonWords {

    static func fixture() throws -> SourceText {
        try W08.source("lexicon/suggest/common-words.yaml")
    }

    @Test func theFixtureHasThreeWordsAndEncodeHasTwoProposalsInFileOrder() throws {
        let words = try CommonWords.load(try Self.fixture())
        #expect(words.proposals.count == 3)
        #expect(Set(words.proposals.keys) == ["encode", "file", "string"])
        let encode = try #require(words.proposals["encode"])
        #expect(encode.count == 2)
        expectScalars(encode[0].yiddish, "קאדירן")
        expectScalars(encode[1].yiddish, "פארשליסלען")
        #expect(encode[0].origin == .loanword)
        #expect(encode[1].origin == .germanic)
        expectScalars(encode[0].register, "technical")
        expectScalars(encode[1].register, "common")
        expectScalars(encode[0].note, "To convert into a coded form.")
        expectScalars(encode[0].etymology, "From German kodieren.")
        #expect(words.proposals["file"]?.count == 1)
        #expect(words.proposals["string"]?.count == 1)
    }

    @Test func aProposalWithAnUnknownOriginFails() throws {
        let source = try Self.fixture()
        let changed = source.text.replacingOccurrences(of: "origin: loanword", with: "origin: martian")
        try #require(changed != source.text)
        do throws(GikhError) {
            _ = try CommonWords.load(SourceText(text: changed, file: source.file))
            Issue.record("expected an error")
        } catch {
            if case .invalidValue(_, key: let key, problem: let problem) = error {
                #expect(key == "origin")
                #expect(problem == .unknownOrigin("martian"))
            } else {
                Issue.record("expected .invalidValue, got \(error)")
            }
        }
    }

    @Test func aSecondItemForTheSameWordFails() throws {
        let source = try Self.fixture()
        let second = [
            "  - english: encode",
            "    proposals:",
            "      - yiddish: פארשליסל",
            "        note: A second item for the same word.",
            "        origin: germanic",
            "        register: common",
            "        etymology: From German.",
            "",
        ].joined(separator: "\n")
        try #require(source.text.hasSuffix("\n"))
        let text = source.text + second
        do throws(GikhError) {
            _ = try CommonWords.load(SourceText(text: text, file: source.file))
            Issue.record("expected an error")
        } catch {
            if case .duplicateSense = error {
            } else {
                Issue.record("expected .duplicateSense, got \(error)")
            }
        }
    }

    @Test func theEmptyListLoads() throws {
        let words = try CommonWords.load(SourceText(text: "format: 1\nwords: []\n", file: "common-words.yaml"))
        #expect(words.proposals.isEmpty)
    }
}
