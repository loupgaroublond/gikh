// HELD (task 0121, N2; D-0083 item 3). Move to Tests/GikhCoreTests/T0121_6_AddPoundKeyword.swift
// once the API below exists; it does not compile against 10af05bd.
//
// Assumed API (new; one added parameter with a default, so today's callers and the locked W08R_3
// and the active T0121_5 calls compile unchanged):
//
//     extension ProjectDictionaryEditor {
//         public static func refuseKeywordWord(
//             _ addition: ProjectNameAddition, spellings: SpellingTable, keywords: KeywordTable,
//             canFollowPound: Bool = false
//         ) throws(LexiconAddRejection)
//     }
//
// `canFollowPound: true` says the name can be written directly after `#` (a project macro's name,
// D-0049). Then, besides today's check (and its R4 exception), the base name is refused exactly
// as A→B's second check refuses it (`AToBConverter`, `keyword(readingName:afterPound: true)`):
// when `#` + the base name in official spelling is the text of a `#` row of the keyword table,
// unless that row's English is `#` + the English base name. The message names the `#` keyword
// (`#available`) and the name, in the form of check 3a.
//
// How `gikh lexicon --add` learns that a name is a macro's is NOT pinned here (no decision says;
// see evidence/W08/0121-tests-report.md, open choice C3). T0121_5 pins, active, that a member and a
// file-scope function named פֿאַראַן() are accepted by the command.
//
// Fixture: none beyond the compiled tables. `פֿאַראַן` is written with `\u{…}` (t0121Faran in
// T0121_5), the scalars of the compiled `#available` row after its `#`.

import Foundation
import Testing
import GikhCore

struct T0121PoundCase: Sendable, CustomTestStringConvertible {
    let english: String
    let yiddish: String
    let canFollowPound: Bool
    /// nil: accepted. Otherwise the keyword's English (ASCII token) the refusal must name.
    let refusedAs: String?
    var testDescription: String { "\(english) = \(yiddish), canFollowPound \(canFollowPound)" }
}

private let poundCases: [T0121PoundCase] = [
    // A macro named פֿאַראַן: `#פֿאַראַן` is `#available`, so A→B keeps the English: refused.
    T0121PoundCase(english: "App.check()", yiddish: t0121Faran + "()", canFollowPound: true, refusedAs: "#available"),
    T0121PoundCase(english: "App.check", yiddish: t0121Faran, canFollowPound: true, refusedAs: "#available"),
    // The same name where it cannot follow `#`: accepted (today's behaviour).
    T0121PoundCase(english: "App.check()", yiddish: t0121Faran + "()", canFollowPound: false, refusedAs: nil),
    // A→B's exception after `#`: the English is the `#` keyword's own (`#available`): accepted.
    T0121PoundCase(english: "App.available()", yiddish: t0121Faran + "()", canFollowPound: true, refusedAs: nil),
    // A macro's name is still subject to the plain rule: קריגן is get's word: refused, naming get.
    T0121PoundCase(english: "App.fetch()", yiddish: "קריגן()", canFollowPound: true, refusedAs: "get"),
    // ... and to its exception (R4): the English is get: accepted (`#קריגן` is no `#` keyword).
    T0121PoundCase(english: "App.get()", yiddish: "קריגן()", canFollowPound: true, refusedAs: nil),
    // A compound that only contains the word: A→B compares whole names: accepted.
    T0121PoundCase(
        english: "App.checkCount()", yiddish: t0121Faran + "\u{05BE}צאל()", canFollowPound: true, refusedAs: nil),
]

@Suite struct T0121_6_AddPoundKeyword {

    @Test(arguments: poundCases)
    func aNameThatCanFollowPoundIsRefusedExactlyWhereAToBRefusesIt(_ testCase: T0121PoundCase) throws {
        let addition = try ProjectNameAddition.parse(english: testCase.english, yiddish: testCase.yiddish, note: nil)
        do {
            try ProjectDictionaryEditor.refuseKeywordWord(
                addition, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled,
                canFollowPound: testCase.canFollowPound)
            #expect(testCase.refusedAs == nil, "\(testCase.testDescription): accepted, but A→B does not write it")
        } catch {
            guard let keyword = testCase.refusedAs else {
                Issue.record("\(testCase.testDescription): refused, but A→B writes it: \(error.message)")
                return
            }
            #expect(
                W08R_3_AddKeywordWords.asciiTokens(error.message).contains(keyword),
                "\(testCase.testDescription): the message does not name \(keyword): \(error.message)")
            #expect(
                Data(error.message.utf8).range(of: Data(testCase.yiddish.utf8)) != nil,
                "\(testCase.testDescription): the message does not show the name: \(error.message)")
        }
    }
}
