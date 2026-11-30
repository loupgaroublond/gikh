// W08.2: `gikh lexicon --add` adds one name to the project dictionary after checking it (TL §5.2).
// Plan: docs/w08-test-plan.md section 3.1. Fixtures: Tests/Fixtures/W08/lexicon/add.

import Foundation
import Testing
import GikhCore

struct AddCase: Sendable, CustomTestStringConvertible {
    let english: String
    let yiddish: String
    /// The exact message, or nil when the result is `expected-added.yaml`.
    let message: String?
    var testDescription: String { english }
}

private let tripStoreAdd = "צולייגן(רייזע:)"
private let shoutYiddish = "גרויסע\(maqaf)אותיות()"

private let addCases: [AddCase] = [
    AddCase(english: "ReiseApp.TripStore.count", yiddish: "צאל", message: nil),
    AddCase(
        english: "ReiseApp.TripStore.insert(trip:)", yiddish: tripStoreAdd,
        message:
            "collision in ReiseApp.TripStore: insert(trip:) = \(tripStoreAdd) has the Yiddish signature of add(trip:) = \(tripStoreAdd) in לעקסיקאן.yaml:9"
    ),
    AddCase(
        english: "ReiseApp.TripStore.add(trip:)", yiddish: "אריינלייגן(רייזע:)",
        message: "collision in ReiseApp.TripStore: add(trip:) is already mapped to \(tripStoreAdd) in לעקסיקאן.yaml:9"),
    AddCase(
        english: "Swift.String.shout()", yiddish: shoutYiddish,
        message:
            "collision in Swift.String: shout() = \(shoutYiddish) has the Yiddish signature of uppercased() = \(shoutYiddish) in ביבליאטעק (dictionary 2)"
    ),
    AddCase(
        english: "ReiseApp.TripStore.remove(trip:)", yiddish: "אוועקנעמען(רייזע:)",
        message: "אוועקנעמען(רייזע:) uses words in neither canonical nor suggested: אוועקנעמען"),
    AddCase(english: "count", yiddish: "צאל", message: "count is not qualified: write <namespace>.<signature>"),
    AddCase(
        english: "ReiseApp.TripStore.add(trip:)", yiddish: "צאל",
        message: "the signatures differ in shape: add(trip:) / צאל"),
]

@Suite struct W08_2_Add {

    static func existing() throws -> SourceText {
        SourceText(text: try W08.text("lexicon/add/project/לעקסיקאן.yaml"), file: "לעקסיקאן.yaml")
    }

    static func otherDictionaries() throws -> [DictionaryEntry] {
        [
            DictionaryEntry(
                dictionary: .bibliotek, namespace: Namespace("Swift.String"),
                english: try Signature(parsing: "uppercased()"),
                yiddish: try Signature(parsing: shoutYiddish), location: nil)
        ]
    }

    /// Parses and adds in one step: both stages throw ``LexiconAddRejection``.
    static func attempt(
        english: String, yiddish: String, existing: SourceText?, fileLabel: String = "לעקסיקאן.yaml"
    ) throws -> Result<String, LexiconAddRejection> {
        let lexicon = try W08.lexicon("lexicon/add/lexicon")
        let others = try otherDictionaries()
        do throws(LexiconAddRejection) {
            let addition = try ProjectNameAddition.parse(english: english, yiddish: yiddish, note: nil)
            return .success(
                try ProjectDictionaryEditor.add(
                    addition, existing: existing, fileLabel: fileLabel, lexicon: lexicon, otherDictionaries: others))
        } catch {
            return .failure(error)
        }
    }

    @Test(arguments: addCases)
    func theResultIsTheExpectedTextOrTheExactMessage(_ testCase: AddCase) throws {
        let result = try Self.attempt(english: testCase.english, yiddish: testCase.yiddish, existing: try Self.existing())
        switch (result, testCase.message) {
        case (.success(let text), nil):
            expectTextBytes(text, try W08.text("lexicon/add/expected-added.yaml"), "added")
        case (.failure(let rejection), let message?):
            expectTextBytes(rejection.message, message, "message of \(testCase.english)")
        case (.success, .some):
            Issue.record("\(testCase.english) was accepted; expected a rejection")
        case (.failure(let rejection), nil):
            Issue.record("\(testCase.english) was rejected: \(rejection.message)")
        }
    }

    @Test func aMissingFileGetsTheHeaderAndTheItem() throws {
        let result = try Self.attempt(english: "ReiseApp.TripStore.count", yiddish: "צאל", existing: nil)
        guard case .success(let text) = result else {
            Issue.record("rejected: \(result)")
            return
        }
        expectTextBytes(text, try W08.text("lexicon/add/expected-new-file.yaml"), "new file")
    }

    @Test func anEmptyNamesListGetsTheItemWithoutABlankLine() throws {
        let empty = SourceText(text: try W08.text("lexicon/add/project/empty-names.yaml"), file: "empty-names.yaml")
        let result = try Self.attempt(
            english: "ReiseApp.TripStore.count", yiddish: "צאל", existing: empty, fileLabel: "empty-names.yaml")
        guard case .success(let text) = result else {
            Issue.record("rejected: \(result)")
            return
        }
        expectTextBytes(text, try W08.text("lexicon/add/expected-empty-names.yaml"), "empty names")
    }

    @Test func theSameYiddishSignatureInAnotherNamespaceIsAccepted() throws {
        let result = try Self.attempt(
            english: "ReiseApp.Other.add(trip:)", yiddish: tripStoreAdd, existing: try Self.existing())
        guard case .success(let text) = result else {
            Issue.record("rejected: \(result)")
            return
        }
        #expect(text.contains("ReiseApp.Other"))
        #expect(text.hasPrefix(try W08.text("lexicon/add/project/לעקסיקאן.yaml")))
    }

    @Test func theNamespaceIsEverythingBeforeTheLastDotOutsideParentheses() throws {
        let addition = try ProjectNameAddition.parse(
            english: "ReiseApp.TripStore.add(trip:)", yiddish: tripStoreAdd, note: nil)
        expectScalars(addition.namespace.path, "ReiseApp.TripStore")
        expectScalars(addition.english.text, "add(trip:)")
        expectScalars(addition.yiddish.text, tripStoreAdd)
    }

    @Test func theItemTextQuotesTheNamesAndKeepsTheNote() throws {
        let addition = try ProjectNameAddition.parse(
            english: "ReiseApp.TripStore.count", yiddish: "צאל", note: nil)
        expectTextBytes(addition.itemText, w08CountItem, "item text")
        let withNote = try ProjectNameAddition.parse(
            english: "ReiseApp.TripStore.count", yiddish: "צאל", note: "How many trips.")
        expectTextBytes(withNote.itemText, w08CountItem + "    note: \"How many trips.\"\n", "item text with note")
    }
}
