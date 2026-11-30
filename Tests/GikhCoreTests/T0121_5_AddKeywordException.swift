// Task 0121, R4 and N2 (D-0083 item 3, making D-0081 item 2 exact): `gikh lexicon --add` refuses
// a keyword's word exactly where A→B refuses to write it.
//
// R4. A→B (`AToBConverter`, check 4, D-0051 item 1) keeps a name's Yiddish when the name's English
// IS the keyword (`keyword.english == bare`): `struct Store { func get() {} }` is written
// `פֿונקציע קריגן()`. So `--add 'App.Store.get()' 'קריגן()'` must be accepted (exit 0, the entry
// appended), not refused with "A→B never writes it". The exception compares the English base
// name with the keyword's English exactly: `Get()` and `set()` (another contextual keyword) with
// `קריגן()` are still refused, naming `get`, as `fetch()` is (W08R_3, locked).
//
// N2, the half that compiles against today's API: A→B's `#` rule (D-0049) applies only to a name
// written directly after `#`, that is a macro's name, and Swift declares macros at file scope
// only. A member (`App.Store.check()`) and a file-scope function (`App.check()`) named
// `פֿאַראַן()` (`#פֿאַראַן` is `#available`) are written by A→B, so `--add` accepts them. The
// refusal for a macro's name is in the held file Tests/Fixtures/T0121/held/
// T0121_6_AddPoundKeyword.swift.txt (it needs an API that says the name can follow `#`).
//
// Through `ProjectDictionaryEditor.refuseKeywordWord(_:spellings:keywords:)` (public since 0116)
// and through the `gikh` executable, in a new temporary directory holding a copy of
// Tests/Fixtures/T0121/add (its lexicon has קריגן, פֿאַראַן, צאל, רייזע as plain words).
// `פֿאַראַן` is written with `\u{…}` (pe with rafe, U+05E4 U+05BF), the scalars of the compiled
// keyword table's `#available` row.

import Foundation
import Testing
import GikhCore

/// `פֿאַראַן`, as the compiled keyword table spells it after `#`.
let t0121Faran = "\u{05E4}\u{05BF}\u{05D0}\u{05B7}\u{05E8}\u{05D0}\u{05B7}\u{05DF}"

struct T0121AddCase: Sendable, CustomTestStringConvertible {
    let english: String
    let yiddish: String
    /// nil: accepted. Otherwise the keyword's English the refusal must name.
    let refusedAs: String?
    var testDescription: String { "\(english) = \(yiddish)" + (refusedAs.map { " (refused: \($0))" } ?? "") }
}

private let addCases: [T0121AddCase] = [
    // R4: the English is the keyword itself: accepted.
    T0121AddCase(english: "App.Store.get()", yiddish: "קריגן()", refusedAs: nil),
    T0121AddCase(english: "App.Store.get(count:)", yiddish: "קריגן(צאל:)", refusedAs: nil),
    T0121AddCase(english: "App.Store.get", yiddish: "קריגן", refusedAs: nil),
    // R4, the neighbours: not the same English, so still refused, naming get.
    T0121AddCase(english: "App.Store.Get()", yiddish: "קריגן()", refusedAs: "get"),
    T0121AddCase(english: "App.Store.set()", yiddish: "קריגן()", refusedAs: "get"),
    T0121AddCase(english: "App.Store.getter()", yiddish: "קריגן()", refusedAs: "get"),
    // N2: names that A→B never writes after `#`: accepted (controls at the head).
    T0121AddCase(english: "App.Store.check()", yiddish: t0121Faran + "()", refusedAs: nil),
    T0121AddCase(english: "App.check()", yiddish: t0121Faran + "()", refusedAs: nil),
    T0121AddCase(english: "App.Store.present", yiddish: t0121Faran, refusedAs: nil),
]

@Suite struct T0121_5_AddKeywordException {

    static func setUp() throws -> URL {
        let t = try W08R.temporaryDirectory("t0121-add")
        try T0121.copyFixtureDirectory("add/lexicon", to: t.appending(path: "lexicon"))
        try T0121.copyFixtureDirectory("add/project", to: t.appending(path: "project"))
        return t
    }

    static func add(_ english: String, _ yiddish: String, in t: URL) throws -> W08R.ProcessResult {
        try W08R.gikh(["lexicon", "--add", english, yiddish, "--project", "project", "--lexicon", "lexicon"], in: t)
    }

    static func containsBytes(_ text: String, _ part: String) -> Bool {
        Data(text.utf8).range(of: Data(part.utf8)) != nil
    }

    /// The library check alone: no refusal where A→B writes the name; a refusal naming the
    /// keyword where it does not.
    @Test(arguments: addCases)
    func theLibraryCheckRefusesExactlyWhereAToBDoes(_ testCase: T0121AddCase) throws {
        let addition = try ProjectNameAddition.parse(english: testCase.english, yiddish: testCase.yiddish, note: nil)
        do {
            try ProjectDictionaryEditor.refuseKeywordWord(
                addition, spellings: SpellingTable.compiled, keywords: KeywordTable.compiled)
            #expect(testCase.refusedAs == nil, "\(testCase.testDescription): accepted, but A→B does not write it")
        } catch {
            guard let keyword = testCase.refusedAs else {
                Issue.record("\(testCase.testDescription): refused, but A→B writes it: \(error.message)")
                return
            }
            #expect(
                W08R_3_AddKeywordWords.asciiTokens(error.message).contains(keyword),
                "\(testCase.testDescription): the message does not name \(keyword): \(error.message)")
        }
    }

    /// The command: an accepted name is appended (exit 0, the `added` line, the entry in the
    /// file, nothing else changed); a refused one leaves every file byte-identical (exit 1).
    @Test(arguments: addCases)
    func theCommandAddsExactlyWhatAToBWrites(_ testCase: T0121AddCase) throws {
        let t = try Self.setUp()
        defer { try? FileManager.default.removeItem(at: t) }
        let before = try W08R.snapshot(t)
        let result = try Self.add(testCase.english, testCase.yiddish, in: t)
        let after = try W08R.snapshot(t)
        if let keyword = testCase.refusedAs {
            W08R.expectSameFiles(before, after, testCase.testDescription)
            #expect(result.status == 1, "\(testCase.testDescription): \(result)")
            #expect(result.standardError.hasPrefix("gikh: lexicon --add: "), "\(result)")
            #expect(
                W08R_3_AddKeywordWords.asciiTokens(result.standardError).contains(keyword),
                "the message does not name the keyword \(keyword): \(result)")
            return
        }
        #expect(result.status == 0, "\(testCase.testDescription): \(result)")
        #expect(result.standardError.isEmpty, "\(testCase.testDescription): \(result)")
        let signature = String(testCase.english.split(separator: ".", omittingEmptySubsequences: false).last!)
        #expect(
            Self.containsBytes(result.standardOutput, "added \(testCase.english) = \(testCase.yiddish) to "),
            "\(testCase.testDescription): \(result)")
        let file = "project/" + ProjectDictionary.fileName
        let text = String(decoding: after[file] ?? Data(), as: UTF8.self)
        #expect(Self.containsBytes(text, "english: \"\(signature)\""), "\(testCase.testDescription): \(text)")
        #expect(Self.containsBytes(text, testCase.yiddish), "\(testCase.testDescription): \(text)")
        var unchanged = before
        unchanged[file] = nil
        var rest = after
        rest[file] = nil
        W08R.expectSameFiles(unchanged, rest, testCase.testDescription)
    }

    /// Control (passes at the head): with check 3a out of the way, the editor's own checks
    /// (lexicon words, collisions with dictionary 1) accept `get() = קריגן()`, so check 3a is the
    /// only thing that refuses it today.
    @Test func theEditorItselfAcceptsTheKeywordsOwnName() throws {
        let addition = try ProjectNameAddition.parse(english: "App.Store.get()", yiddish: "קריגן()", note: nil)
        let lexicon = try Lexicon.load(directory: T0121.fixtureURL("add/lexicon"))
        let existing = SourceText(
            text: try String(
                contentsOf: T0121.fixtureURL("add/project").appending(path: ProjectDictionary.fileName), encoding: .utf8),
            file: ProjectDictionary.fileName)
        let text = try ProjectDictionaryEditor.add(
            addition, existing: existing, fileLabel: ProjectDictionary.fileName, lexicon: lexicon,
            otherDictionaries: KeywordTable.compiled.dictionaryEntries)
        #expect(Self.containsBytes(text, "english: \"get()\""), "\(text)")
    }
}
