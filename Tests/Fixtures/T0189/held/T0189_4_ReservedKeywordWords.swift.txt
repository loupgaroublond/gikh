// Task 0189, ruling B5 (D-0144 item 8, "option 2"): a reserved keyword's Yiddish word may not be
// used for any other English word; the lexicon check refuses it.
//
// This reverses the default (sharing allowed, reported as `KeywordIssue.sharedYiddish`, the shared
// word written in backticks when it is a name).
//
// Measured on `9d82ac23` (evidence/W09/0189-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0189_4_ReservedKeywordWords {

    struct Sharing: Sendable, CustomTestStringConvertible {
        /// A reserved keyword of Swift and another English word.
        var keyword: String
        var other: String
        /// The tier of the keyword's entry and of the other entry.
        var keywordTier: String
        var otherTier: String
        var testDescription: String { "\(keyword) [\(keywordTier)] and \(other) [\(otherTier)]" }
    }

    static let sharings: [Sharing] = [
        Sharing(keyword: "repeat", other: "again", keywordTier: "suggested", otherTier: "suggested"),
        Sharing(keyword: "repeat", other: "again", keywordTier: "canonical", otherTier: "suggested"),
        Sharing(keyword: "repeat", other: "again", keywordTier: "suggested", otherTier: "canonical"),
        Sharing(keyword: "repeat", other: "again", keywordTier: "canonical", otherTier: "canonical"),
        Sharing(keyword: "for", other: "before", keywordTier: "suggested", otherTier: "suggested"),
        Sharing(keyword: "return", other: "back", keywordTier: "canonical", otherTier: "suggested"),
        Sharing(keyword: "class", other: "grade", keywordTier: "suggested", otherTier: "suggested"),
        Sharing(keyword: "nil", other: "nothing", keywordTier: "suggested", otherTier: "suggested"),
    ]

    /// The shared word, and a word nothing shares.
    static let shared = "נאכאמאל"
    static let apart = "שפעטער"

    /// The lexicon of `sharing`: one unrelated entry first in each tier (line 4), then the
    /// keyword's entry and the other entry, each on line 5 of its tier's file, or on lines 5 and 6
    /// when both are in one tier. `otherWord` is the Yiddish of the other entry.
    static func tiers(_ sharing: Sharing, otherWord: String) -> (canonical: [String], suggested: [String]) {
        var canonical = [T0189.entry("אבג", "first")]
        var suggested = [T0189.entry("דהז", "second")]
        let keyword = T0189.entry(shared, sharing.keyword, "keyword: true")
        let other = T0189.entry(otherWord, sharing.other)
        if sharing.keywordTier == "canonical" { canonical.append(keyword) } else { suggested.append(keyword) }
        if sharing.otherTier == "canonical" { canonical.append(other) } else { suggested.append(other) }
        return (canonical, suggested)
    }

    @Test(arguments: sharings)
    func theLexiconCheckRefusesAReservedKeywordsWordOnAnotherEnglishWord(sharing: Sharing) throws {
        let tiers = Self.tiers(sharing, otherWord: Self.shared)
        let result = try T0189.check(canonical: tiers.canonical, suggested: tiers.suggested)
        #expect(result.status == 1, "\(result)")
        // The refusal names one of the two entries by its file and line.
        let output = result.standardOutput + result.standardError
        let otherLine = sharing.keywordTier == sharing.otherTier ? 6 : 5
        #expect(
            T0189.names(output, file: "\(sharing.keywordTier).yaml", line: 5)
                || T0189.names(output, file: "\(sharing.otherTier).yaml", line: otherLine),
            "neither entry is named: \(result)")
    }

    // MARK: Controls (pass on 9d82ac23)

    /// The same lexicons with a word of its own for the other English word pass the check.
    @Test(arguments: sharings)
    func control_theLexiconCheckAcceptsTheSameLexiconWithoutTheSharing(sharing: Sharing) throws {
        let tiers = Self.tiers(sharing, otherWord: Self.apart)
        let result = try T0189.check(canonical: tiers.canonical, suggested: tiers.suggested)
        #expect(result.status == 0, "\(result)")
    }

    /// No keyword of the real lexicon shares its word (D-0144 item 8: "No word is shared today").
    @Test func control_noKeywordOfTheRealLexiconSharesItsWord() throws {
        let build = try KeywordTable.generate(from: try T0189.realLexicon())
        let shared = build.issues.filter { if case .sharedYiddish = $0 { return true } else { return false } }
        #expect(shared.isEmpty, "\(shared)")
    }

    /// The keywords of the cases are reserved words of Swift, not contextual ones: in
    /// `SwiftKeywords.all` they stand before the `#` keywords, which the contextual ones follow.
    @Test func control_theKeywordsOfTheCasesAreReservedWords() throws {
        let firstHash = try #require(SwiftKeywords.all.firstIndex { $0.hasPrefix("#") })
        for sharing in Self.sharings {
            let index = try #require(SwiftKeywords.all.firstIndex(of: sharing.keyword), "\(sharing.keyword)")
            #expect(index < firstHash, "\(sharing.keyword)")
        }
    }
}
