// Task 0116, F3 (D-0072 item 1): `gikh lexicon --add` refuses a Yiddish name that is a keyword's
// word in any of its spellings (the official word, or a variant the compiled spelling table
// records for it, D-0045, D-0051), with a message naming the keyword, exit 1, and writes nothing:
// every file of the project and of the lexicon stays byte-identical, and no file is created.
// A→B never writes such a name (it keeps the English with the `keywordCollision` warning), so an
// entry for it could never take effect. docs/tooling.md §5.2.2 is to say so (not tested here).
//
// Run through the `gikh` executable, in a new temporary directory holding a copy of
// Tests/Fixtures/W08R/add (a lexicon whose suggested tier has the keyword words as plain words,
// as the real lexicon has them, and a project dictionary). Dictionaries 1, 2 and 5 are the
// compiled defaults.
//
// Not pinned (no decision says): an argument label that is a keyword's word
// (`make(אויב:)`); a name with a keyword's word as one part of a compound (`פֿונקציע־צאל`) is
// pinned as accepted, since A→B compares whole names.

import Foundation
import Testing
import GikhCore

struct KeywordWordCase: Sendable, CustomTestStringConvertible {
    let english: String
    let yiddish: String
    /// The keyword's English text the message must name.
    let keyword: String
    /// False: the project has no לעקסיקאן.yaml yet (it must not be created).
    let withProjectFile: Bool
    var testDescription: String { "\(english) = \(yiddish) (\(keyword))" }
}

private let keywordWordCases: [KeywordWordCase] = [
    KeywordWordCase(english: "App.Store.run()", yiddish: "פֿונקציע()", keyword: "func", withProjectFile: true),
    KeywordWordCase(english: "App.Store.value", yiddish: "לאָז", keyword: "let", withProjectFile: true),
    KeywordWordCase(english: "App.Store", yiddish: "אויב", keyword: "if", withProjectFile: true),
    KeywordWordCase(english: "App.Store", yiddish: "אויב", keyword: "if", withProjectFile: false),
    KeywordWordCase(english: "App.Store.make()", yiddish: "שאַפֿן()", keyword: "init", withProjectFile: true),
    // The unpointed variant the compiled spelling table records for init's word.
    KeywordWordCase(english: "App.Store.make()", yiddish: "שאפן()", keyword: "init", withProjectFile: true),
    // A contextual keyword's word.
    KeywordWordCase(english: "App.Store.fetch()", yiddish: "קריגן()", keyword: "get", withProjectFile: true),
]

@Suite struct W08R_3_AddKeywordWords {

    /// T/project (with or without its לעקסיקאן.yaml) and T/lexicon, copies of the fixture.
    static func setUp(withProjectFile: Bool) throws -> URL {
        let t = try W08R.temporaryDirectory("add")
        try W08R.copyFixtureDirectory("add/lexicon", to: t.appending(path: "lexicon"))
        try W08R.copyFixtureDirectory("add/project", to: t.appending(path: "project"))
        if !withProjectFile {
            try FileManager.default.removeItem(at: t.appending(path: "project").appending(path: ProjectDictionary.fileName))
        }
        return t
    }

    static func add(_ english: String, _ yiddish: String, in t: URL) throws -> W08R.ProcessResult {
        try W08R.gikh(["lexicon", "--add", english, yiddish, "--project", "project", "--lexicon", "lexicon"], in: t)
    }

    /// The ASCII words of `text` (runs of letters, digits, `_`, `#`).
    static func asciiTokens(_ text: String) -> Set<String> {
        var tokens: Set<String> = []
        var current = ""
        for scalar in text.unicodeScalars {
            if scalar.isASCII, scalar.properties.isAlphabetic || ("0"..."9").contains(scalar) || scalar == "_" || scalar == "#" {
                current.unicodeScalars.append(scalar)
            } else {
                if !current.isEmpty { tokens.insert(current) }
                current = ""
            }
        }
        if !current.isEmpty { tokens.insert(current) }
        return tokens
    }

    static func containsBytes(_ text: String, _ part: String) -> Bool {
        Data(text.utf8).range(of: Data(part.utf8)) != nil
    }

    @Test(arguments: keywordWordCases)
    func aKeywordsWordIsRefusedNamingTheKeywordAndNothingIsWritten(_ testCase: KeywordWordCase) throws {
        let t = try Self.setUp(withProjectFile: testCase.withProjectFile)
        defer { try? FileManager.default.removeItem(at: t) }
        let before = try W08R.snapshot(t)
        let result = try Self.add(testCase.english, testCase.yiddish, in: t)
        W08R.expectSameFiles(before, try W08R.snapshot(t), testCase.testDescription)
        #expect(result.status == 1, "\(testCase.testDescription): \(result)")
        #expect(result.standardOutput.isEmpty, "\(testCase.testDescription): \(result)")
        #expect(result.standardError.hasPrefix("gikh: lexicon --add: "), "\(result)")
        #expect(
            Self.asciiTokens(result.standardError).contains(testCase.keyword),
            "the message does not name the keyword \(testCase.keyword): \(result)")
        #expect(Self.containsBytes(result.standardError, testCase.yiddish), "the message does not show the name: \(result)")
        #expect(!result.standardError.contains("neither canonical nor suggested"), "refused for another reason: \(result)")
        #expect(!result.standardError.contains("note:"), "\(result)")
    }

    // Controls: the fixture accepts an ordinary word, and a compound that only contains a
    // keyword's word (both pass at the W08 head).

    @Test func anOrdinaryWordIsAdded() throws {
        let t = try Self.setUp(withProjectFile: true)
        defer { try? FileManager.default.removeItem(at: t) }
        let result = try Self.add("App.Store.count", "צאל", in: t)
        #expect(result.status == 0, "\(result)")
        let text = try String(
            contentsOf: t.appending(path: "project").appending(path: ProjectDictionary.fileName), encoding: .utf8)
        #expect(Self.containsBytes(text, "english: \"count\""), "\(text)")
    }

    @Test func aCompoundThatContainsAKeywordsWordIsAdded() throws {
        let t = try Self.setUp(withProjectFile: true)
        defer { try? FileManager.default.removeItem(at: t) }
        let result = try Self.add("App.Store.runCount()", "פֿונקציע\u{05BE}צאל()", in: t)
        #expect(result.status == 0, "\(result)")
    }
}
