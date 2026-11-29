// W06, smaller parts: ABWarning messages, SourceMode.detect, ProjectDictionary.appending.
// Plan: docs/w06-test-plan.md section 7. Messages: docs/a-to-b.md section 7.

import Foundation
import Testing
import GikhCore

@Suite struct W06_0_Parts {

    // MARK: 7.1 ABWarning.message and line(file:)

    struct MessageCase: Sendable, CustomTestStringConvertible {
        let kind: ABWarning.Kind
        let message: String
        var testDescription: String { W06.fp(kind) }
    }

    /// One value of every kind, with its message exactly as AB section 7.
    static let messageCases: [MessageCase] = [
        MessageCase(
            kind: .untranslatedWord(word: "frobnicate", name: "frobnicateCount"),
            message: #"no lexicon word for "frobnicate"; it stays English in "frobnicateCount""#),
        MessageCase(
            kind: .ambiguousWord(word: "open", name: "openDoors", senses: ["עפענען", "אפן"]),
            message:
                #""open" has several senses (עפענען, אפן) and no dictionary entry chooses one; it stays English in "openDoors""#
        ),
        MessageCase(
            kind: .keywordCollision(name: "list", yiddish: "רשימה", keyword: "enum"),
            message: #""list" would be written "רשימה", the word of the keyword "enum"; the name stays English"#),
        MessageCase(
            kind: .compilationCondition(name: "DEBUG"),
            message: #""DEBUG" is a compilation condition; it stays English"#),
        MessageCase(
            kind: .dictionaryDisagreement(name: "x", candidates: ["א", "ב"], wrote: "א"),
            message: #"dictionary entries give "x" several Yiddish names (א, ב); wrote "א""#),
        MessageCase(
            kind: .bareRegexRewritten,
            message: #"bare regex literal written as #/…/# (Mode B has no bare regex literal)"#),
        MessageCase(
            kind: .slashParenRewritten,
            message: #""/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)"#),
        MessageCase(
            kind: .ambiguousYiddish(word: "פון", name: "פון", candidates: ["from", "of"], wrote: "from"),
            message: #""פון" in "פון" could be from, of; wrote "from""#),
        MessageCase(
            kind: .ambiguousYiddish(
                word: "פון", name: "לאדן(פון:)", candidates: ["Store.Box.load(from:)", "Store.Crate.load(of:)"],
                wrote: "from"),
            message: #""פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from""#),
        MessageCase(
            kind: .untranslatedYiddish(word: "גלעקל", name: "גלעקל־טאן"),
            message: #"no English for "גלעקל"; it stays as written in "גלעקל־טאן""#),
        MessageCase(
            kind: .indexNotUsable,
            message: "the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only"),
    ]

    @Test(arguments: messageCases)
    func messageIsExactlyAsSpecified(_ c: MessageCase) {
        let warning = ABWarning(kind: c.kind, position: TextPosition(offset: 40, utf8Offset: 52, line: 3, column: 14))
        W06.expectBytes(warning.message, c.message, "message of \(W06.fp(c.kind))")
        W06.expectBytes(warning.line(file: "f"), "f:3:14: warning: " + c.message, "line(file:) of \(W06.fp(c.kind))")
    }

    @Test func lineUsesTheFileAsGivenAndTheWarningsPosition() {
        let warning = ABWarning(
            kind: .compilationCondition(name: "DEBUG"), position: TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1))
        W06.expectBytes(
            warning.line(file: "Tests/Fixtures/W06/corpus/syntax.swift"),
            #"Tests/Fixtures/W06/corpus/syntax.swift:1:1: warning: "DEBUG" is a compilation condition; it stays English"#,
            "line(file:) at 1:1")
        let later = ABWarning(kind: .indexNotUsable, position: TextPosition(offset: 9, utf8Offset: 9, line: 120, column: 7))
        W06.expectBytes(
            later.line(file: "main.gikh"),
            "main.gikh:120:7: warning: the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only",
            "line(file:) at 120:7")
    }

    // MARK: 7.2 SourceMode.detect

    @Test func sourceModeDetect() {
        #expect(SourceMode.detect(path: "a.gikh", text: "", mapExists: false) == .modeB)
        #expect(SourceMode.detect(path: "a.swift", text: "let x = 1\n", mapExists: false) == .modeA)
        let modeC = "#sourceLocation(file: \"/a.gikh\", line: 1)\nx\n"
        #expect(SourceMode.detect(path: "a.swift", text: modeC, mapExists: true) == .modeC)
        #expect(SourceMode.detect(path: "a.swift", text: modeC, mapExists: false) == .modeA)
        #expect(SourceMode.detect(path: "a.txt", text: "", mapExists: false) == nil)
    }

    // MARK: 7.3 ProjectDictionary.appending

    @Test func appendingNothingToNoFileGivesTheHeader() throws {
        W06.expectBytes(try ProjectDictionary.appending([], to: nil), "format: 1\nnames:\n", "appending([], to: nil)")
    }

    @Test func appendingTheStoreEntriesToNoFileGivesTheExpectedFile() throws {
        let expected = try W06.rawText(W06.projectDictionaryFixture)
        W06.expectBytes(
            try ProjectDictionary.appending(try W06.storeAdditions(), to: nil), expected,
            "appending(<store entries>, to: nil)")
    }

    @Test func appendingAddsALineEndWhenTheExistingTextHasNone() throws {
        let expected = try W06.rawText(W06.projectDictionaryFixture)
        let lines = W06.lines(expected)
        #expect(lines.count == 11, "the expected file has 10 lines and a final line end")
        let firstSix = lines[0..<6].joined(separator: "\n")
        #expect(firstSix.unicodeScalars.last != "\n" && W06.contains(lines[5], "note:"), "six lines, no final line end")
        let second = try W06.storeAdditions()[1]
        W06.expectBytes(
            try ProjectDictionary.appending([second], to: firstSix), expected,
            "appending(<second entry>, to: <first six lines, no final line end>)")
    }

    @Test(arguments: [
        "format: 1\nnames: []\n",
        "names:\n  - {namespace: A, english: a, yiddish: א}\nformat: 1\n",
    ])
    func appendingWhereNamesIsNotAnOpenLastKeyFails(_ existing: String) throws {
        let additions = try W06.storeAdditions()
        do throws(ProjectDictionaryWriteError) {
            let text = try ProjectDictionary.appending(additions, to: existing)
            Issue.record("expected cannotAppend for \(W06.fp(existing)), got \(W06.fp(text))")
        } catch {
            #expect(error == .cannotAppend, "for \(W06.fp(existing)): \(W06.fp(error))")
        }
    }

    @Test func appendingAnEntryWithLatinInItsYiddishIsAnInvalidResult() throws {
        let bad = try W06.entry(.project, "Store.Box", "load(from:)", "לאדןx(פון:)")
        do throws(ProjectDictionaryWriteError) {
            let text = try ProjectDictionary.appending([bad], to: nil)
            Issue.record("expected invalidResult, got \(W06.fp(text))")
        } catch {
            guard case .invalidResult = error else {
                Issue.record("expected invalidResult, got \(W06.fp(error))")
                return
            }
        }
    }
}
