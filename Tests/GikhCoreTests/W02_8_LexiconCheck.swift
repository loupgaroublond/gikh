// W02.8: the lexicon check lists every Yiddish word used in dictionaries 1, 2, 3 and 5 that is
// in neither canonical nor suggested. A fixture containing one missing word reports exactly
// that word.
// Plan: docs/w02-test-plan.md section 10. Lexicon: Tests/Fixtures/W02/words.

import Testing
import GikhCore

struct WordsCase: Sendable, CustomTestStringConvertible {
    let signature: String
    let words: [String]
    var testDescription: String { signature }
}

private let func_ = "\u{05E4}\u{05BF}ונקציע"

@Suite struct W02_8_LexiconCheck {

    /// The input of the criterion: dictionaries 1, 2, 3 and 5, in that order.
    static func criterionInput(_ lexicon: Lexicon) throws -> [DictionaryEntry] {
        let dictionary1 = lexicon.keywordEntries
        let dictionary2 = [try plainEntry(.bibliotek, "Foundation.URLSession", "data(from:)", "דאטן(פון:)")]
        let dictionary3 = try ProjectDictionary.load(try W02.source("project/check.yaml")).entries
        let dictionary5 = [try plainEntry(.macrosAndSelectors, "SwiftUI", "Stack", "״שטאפל")]
        return dictionary1 + dictionary2 + dictionary3 + dictionary5
    }

    // MARK: 10a. The criterion

    @Test func theFixtureReportsExactlyTheOneMissingWord() throws {
        let lexicon = try W02.lexicon("words")
        let input = try Self.criterionInput(lexicon)
        #expect(input.count == 1 + 1 + 5 + 1)
        let missing = LexiconCheck.missingWords(in: input, lexicon: lexicon)
        let expected = [
            MissingWord(
                word: "קראם",
                usedBy: [try projectEntry("check.yaml", 3, "ReiseApp", "TripStore", "״רייזע־קראם")])
        ]
        #expect(missing.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func theKeywordDictionaryComesFromTheLexicon() throws {
        let lexicon = try W02.lexicon("words")
        let keywords = lexicon.keywordEntries
        let expected = DictionaryEntry(
            dictionary: .keywords, namespace: .keywords,
            english: Signature(baseName: "func", argumentLabels: nil),
            yiddish: Signature(baseName: func_, argumentLabels: nil),
            location: Loc(file: "canonical.yaml", line: 19))
        #expect(keywords.map { fp($0) } == [fp(expected)])
    }

    // MARK: 10b. More cases

    @Test func emptyInputAndDictionaryOneAloneReportNothing() throws {
        let lexicon = try W02.lexicon("words")
        #expect(LexiconCheck.missingWords(in: [], lexicon: lexicon).isEmpty)
        #expect(LexiconCheck.missingWords(in: lexicon.keywordEntries, lexicon: lexicon).isEmpty)
    }

    @Test func aWordUsedByTwoEntriesIsReportedOnceWithBothEntriesInInputOrder() throws {
        let lexicon = try W02.lexicon("words")
        let first = try projectEntry("p.yaml", 3, "App", "storeA", "קראם")
        let second = try projectEntry("p.yaml", 4, "App", "storeB", "דאטן־קראם")
        let missing = LexiconCheck.missingWords(in: [first, second], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "קראם", usedBy: [first, second]))])
        // The input order decides, not the namespace or the line.
        let reversed = LexiconCheck.missingWords(in: [second, first], lexicon: lexicon)
        #expect(reversed.map { fp($0) } == [fp(MissingWord(word: "קראם", usedBy: [second, first]))])
    }

    @Test func anEntryUsingAMissingWordTwiceIsListedOnce() throws {
        let lexicon = try W02.lexicon("words")
        let entry = try projectEntry("p.yaml", 3, "App", "storeStore", "קראם־קראם")
        let missing = LexiconCheck.missingWords(in: [entry], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "קראם", usedBy: [entry]))])
    }

    @Test func differentMissingWordsAreListedInOrderOfFirstUse() throws {
        let lexicon = try W02.lexicon("words")
        let one = try projectEntry("p.yaml", 3, "App", "a", "קראם")
        let two = try projectEntry("p.yaml", 4, "App", "b", "בלאט־קראם")
        let three = try projectEntry("p.yaml", 5, "App", "c", "דאטן־בלאט")
        let missing = LexiconCheck.missingWords(in: [one, two, three], lexicon: lexicon)
        #expect(
            missing.map { fp($0) } == [
                fp(MissingWord(word: "קראם", usedBy: [one, two])),
                fp(MissingWord(word: "בלאט", usedBy: [two, three])),
            ])
    }

    @Test func missingWordsOfOneEntryAreInSignatureOrder() throws {
        let lexicon = try W02.lexicon("words")
        let entry = try projectEntry("p.yaml", 3, "App", "add(item:)", "בלאט־קראם(פאקעט:)")
        let missing = LexiconCheck.missingWords(in: [entry], lexicon: lexicon)
        #expect(
            missing.map { fp($0) } == [
                fp(MissingWord(word: "בלאט", usedBy: [entry])),
                fp(MissingWord(word: "קראם", usedBy: [entry])),
                fp(MissingWord(word: "פאקעט", usedBy: [entry])),
            ])
    }

    @Test func wordsInArgumentLabelsAreChecked() throws {
        let lexicon = try W02.lexicon("words")
        let entry = try projectEntry("p.yaml", 3, "App", "load(store:)", "דאטן(קראם:)")
        let missing = LexiconCheck.missingWords(in: [entry], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "קראם", usedBy: [entry]))])
    }

    @Test func aVariantSpellingIsReportedMissing() throws {
        let lexicon = try W02.lexicon("words")
        let variant = try projectEntry("p.yaml", 3, "App", "f", "פונקציע")
        let official = try projectEntry("p.yaml", 4, "App", "g", func_)
        let missing = LexiconCheck.missingWords(in: [variant, official], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "פונקציע", usedBy: [variant]))])
    }

    @Test func acronymsAndLowerCaseAcronymsAreLookedUpAsWholeWords() throws {
        let lexicon = try W02.lexicon("words")
        let known = try projectEntry("p.yaml", 3, "App", "a", "ור״ל־ורל־הטטפ״ס")
        let unknown = try projectEntry("p.yaml", 4, "App", "b", "ור״ל־אבג״ד")
        #expect(LexiconCheck.missingWords(in: [known], lexicon: lexicon).isEmpty)
        let missing = LexiconCheck.missingWords(in: [unknown], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "אבג״ד", usedBy: [unknown]))])
    }

    @Test func nonWordPartsOfNamesAreNotChecked() throws {
        let lexicon = try W02.lexicon("words")
        let entries = [
            try projectEntry("p.yaml", 3, "App", "a(_:)", "דאטן(_:)"),
            try projectEntry("p.yaml", 4, "App", "b2", "דאטן2"),
            try projectEntry("p.yaml", 5, "App", "c", "_דאטן"),
            try projectEntry("p.yaml", 6, "App", "d", "״דאטן־Foo"),
            try projectEntry("p.yaml", 7, "App", "e", "Foo"),
        ]
        #expect(LexiconCheck.missingWords(in: entries, lexicon: lexicon).isEmpty)
    }

    @Test func dictionariesTwoAndFiveAreChecked() throws {
        let lexicon = try W02.lexicon("words")
        let bibliotek = try plainEntry(.bibliotek, "Foundation.URLSession", "data(from:)", "דאטן(קראם:)")
        let macro = try plainEntry(.macrosAndSelectors, "SwiftUI", "Stack", "״בלאט")
        let missing = LexiconCheck.missingWords(in: [bibliotek, macro], lexicon: lexicon)
        #expect(
            missing.map { fp($0) } == [
                fp(MissingWord(word: "קראם", usedBy: [bibliotek])),
                fp(MissingWord(word: "בלאט", usedBy: [macro])),
            ])
    }

    @Test func aWordOnlyInADroppedSuggestedEntryIsMissingButASurvivingOneIsNot() throws {
        let lexicon = try W02.lexicon("tiers")
        let dropped = try projectEntry("p.yaml", 3, "App", "session", "סעסיע")
        let surviving = try projectEntry("p.yaml", 4, "App", "stack", "שטאפל")
        let canonical = try projectEntry("p.yaml", 5, "App", "data", "דאטן")
        let missing = LexiconCheck.missingWords(in: [dropped, surviving, canonical], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "סעסיע", usedBy: [dropped]))])
    }

    @Test func aWordOnlyInTheCandidatesTierIsMissing() throws {
        // The words fixture has קראם (and its alternative spelling) as candidates only.
        let lexicon = try W02.lexicon("words")
        let entry = try projectEntry("p.yaml", 3, "App", "g", "געשע\u{05E4}\u{05BF}ט")
        let missing = LexiconCheck.missingWords(in: [entry], lexicon: lexicon)
        #expect(missing.map { fp($0) } == [fp(MissingWord(word: "געשע\u{05E4}\u{05BF}ט", usedBy: [entry]))])
    }

    // MARK: 10c. yiddishWords(of:)

    static let wordsCases: [WordsCase] = [
        WordsCase(signature: "״רייזע־קראם", words: ["רייזע", "קראם"]),
        WordsCase(signature: "דאטן(פון:)", words: ["דאטן", "פון"]),
        WordsCase(signature: "(פון:)", words: ["פון"]),
        WordsCase(signature: "שטעלן(_:פון:)", words: ["שטעלן", "פון"]),
        WordsCase(signature: "ור״ל־זיצונג2", words: ["ור״ל", "זיצונג"]),
        WordsCase(signature: "_שפייכלער", words: ["שפייכלער"]),
        WordsCase(signature: "ורל־Foo", words: ["ורל"]),
        WordsCase(signature: "דאטן־דאטן", words: ["דאטן", "דאטן"]),
        WordsCase(signature: "Foo", words: []),
        // Beyond the plan's list.
        WordsCase(signature: "״דאטן(פון:)", words: ["דאטן", "פון"]),
        WordsCase(signature: "דאטן(_:)", words: ["דאטן"]),
        WordsCase(signature: "reload()", words: []),
        WordsCase(signature: "x(הטטפ״ס:ורל:)", words: ["הטטפ״ס", "ורל"]),
        WordsCase(signature: "דאטן_נעץ3פון", words: ["דאטן", "נעץ", "פון"]),
        WordsCase(
            signature: "\u{05E4}\u{05BF}ון(\u{05E4}\u{05BF}ון:)", words: ["\u{05E4}\u{05BF}ון", "\u{05E4}\u{05BF}ון"]),
    ]

    @Test("the Yiddish words of a signature, in order", arguments: wordsCases)
    func yiddishWords(_ c: WordsCase) throws {
        let signature = try Signature(parsing: c.signature)
        let words = LexiconCheck.yiddishWords(of: signature)
        #expect(words.map { fp($0) } == c.words.map { fp($0) }, "\(c.signature)")
    }
}
