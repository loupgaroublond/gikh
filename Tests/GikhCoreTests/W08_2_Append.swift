// W08.2: lexicon files are edited by minimal textual appends (TL §5.1).
// Plan: docs/w08-test-plan.md section 3.1. Fixtures: Tests/Fixtures/W08/lexicon/add.

import Foundation
import Testing
import GikhCore

/// The item the expected files append: `ReiseApp.TripStore` `count` `צאל`.
let w08CountItem = "  - namespace: ReiseApp.TripStore\n    english: \"count\"\n    yiddish: \"צאל\"\n"

@Suite struct W08_2_Append {

    @Test func appendingToTheProjectDictionaryGivesTheExpectedFile() throws {
        let original = try W08.text("lexicon/add/project/לעקסיקאן.yaml")
        let result = try YAMLAppend.appending(items: [w08CountItem], toList: "names", in: original)
        expectTextBytes(result, try W08.text("lexicon/add/expected-added.yaml"), "added")
        // Every existing byte is kept; the text is added at the end after one empty line.
        #expect(result.hasPrefix(original))
        expectTextBytes(String(result.dropFirst(original.count)), "\n" + w08CountItem, "appended part")
    }

    @Test func appendingToAnEmptyListTurnsItIntoABlockListWithoutABlankLine() throws {
        let original = try W08.text("lexicon/add/project/empty-names.yaml")
        let result = try YAMLAppend.appending(items: [w08CountItem], toList: "names", in: original)
        expectTextBytes(result, try W08.text("lexicon/add/expected-empty-names.yaml"), "empty names")
    }

    @Test func aTextWithoutAFinalNewlineGetsOneFirst() throws {
        var original = try W08.text("lexicon/add/project/לעקסיקאן.yaml")
        try #require(original.hasSuffix("\n"))
        original.removeLast()
        let result = try YAMLAppend.appending(items: [w08CountItem], toList: "names", in: original)
        expectTextBytes(result, try W08.text("lexicon/add/expected-added.yaml"), "no final newline")
    }

    @Test func aFileWhoseLastTopLevelKeyIsNotTheListIsRefused() {
        let text = "format: 1\nnames:\n  - namespace: A\n    english: b\n    yiddish: c\nother: 1\n"
        do throws(YAMLAppend.Problem) {
            _ = try YAMLAppend.appending(items: [w08CountItem], toList: "names", in: text)
            Issue.record("expected .listNotLast")
        } catch {
            #expect(error == .listNotLast(key: "names"))
        }
    }

    @Test func aFileWithoutTheListKeyIsRefused() {
        let text = "format: 1\nother: []\n"
        do throws(YAMLAppend.Problem) {
            _ = try YAMLAppend.appending(items: [w08CountItem], toList: "names", in: text)
            Issue.record("expected .listNotLast")
        } catch {
            #expect(error == .listNotLast(key: "names"))
        }
    }

    @Test func twoItemsAreEachPrecededByAnEmptyLine() throws {
        let original = try W08.text("lexicon/add/project/לעקסיקאן.yaml")
        let second = "  - namespace: ReiseApp.TripStore\n    english: \"remove(trip:)\"\n    yiddish: \"x\"\n"
        let result = try YAMLAppend.appending(items: [w08CountItem, second], toList: "names", in: original)
        expectTextBytes(result, original + "\n" + w08CountItem + "\n" + second, "two items")
    }

    @Test func quotedEscapesTheBackslashAndTheQuote() {
        expectTextBytes(YAMLAppend.quoted("a\"b\\c"), "\"a\\\"b\\\\c\"", "quoted")
        expectTextBytes(YAMLAppend.quoted("plain"), "\"plain\"", "plain")
    }
}
