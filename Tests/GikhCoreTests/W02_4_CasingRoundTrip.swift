// W02.4: for a fixture list of English names, English -> Yiddish -> English is identical.
// The list covers lower case, Capitalized, camelCase with several humps, leading underscore,
// snake_case, digits, and acronyms in their upper-case (ור״ל) and lower-case (ורל) forms.
// Plan: docs/w02-test-plan.md section 5. Lexicon: Tests/Fixtures/W02/words (placeholder words).
// Every comparison is by Unicode scalars and nothing is stripped, trimmed or normalized.

import Testing
import GikhCore

/// An English name and the Yiddish name it must convert to (and back from).
struct NameCase: Sendable, CustomTestStringConvertible {
    let covers: String
    let english: String
    let yiddish: String
    init(_ covers: String, _ english: String, _ yiddish: String) {
        self.covers = covers
        self.english = english
        self.yiddish = yiddish
    }
    var testDescription: String { "\(english)  (\(covers))" }
}

/// A name with an unknown word: the word stays English and is reported.
struct UntranslatedCase: Sendable, CustomTestStringConvertible {
    let english: String
    let yiddish: String
    let words: [String]
    var testDescription: String { english }
}

struct AmbiguousCase: Sendable, CustomTestStringConvertible {
    let english: String
    var testDescription: String { english }
}

struct YiddishSideCase: Sendable, CustomTestStringConvertible {
    let input: String
    let text: String
    let issues: [ConversionIssue]
    let note: String
    var testDescription: String { note }
}

private let canonicalFile = "canonical.yaml"

@Suite struct W02_4_CasingRoundTrip {

    // MARK: 5a. The round-trip list

    static let roundTripCases: [NameCase] = [
        NameCase("lower case", "data", "דאטן"),
        NameCase("Capitalized", "Data", "״דאטן"),
        NameCase("single letter", "d", "ד"),
        NameCase("single capital", "D", "״ד"),
        NameCase("two humps", "dataSession", "דאטן־זיצונג"),
        NameCase("Capitalized, two humps", "NavigationStack", "״נאוויגאציע־שטאפל"),
        NameCase("design-doc example", "isEmpty", "איז־ליידיק"),
        NameCase("three humps", "netSessionData", "נעץ־זיצונג־דאטן"),
        NameCase("leading underscore", "_storage", "_שפייכלער"),
        NameCase("leading underscore, Capitalized", "_Storage", "_״שפייכלער"),
        NameCase("two leading underscores", "__data", "__דאטן"),
        NameCase("trailing underscore", "data_", "דאטן_"),
        NameCase("snake_case", "user_name", "באניצער_נאמען"),
        NameCase("Snake_Case", "User_Name", "״באניצער_״נאמען"),
        NameCase("just an underscore", "_", "_"),
        NameCase("digits, then a hump", "base64Encoded", "באזע64־קאדירט"),
        NameCase("digits, no hump", "base64encoded", "באזע64קאדירט"),
        NameCase("digits, lower letter", "point3d", "פונקט3ד"),
        NameCase("digits, capital letter", "Point3D", "״פונקט3־ד"),
        NameCase("trailing digits", "netData2", "נעץ־דאטן2"),
        NameCase("acronym, upper", "URL", "ור״ל"),
        NameCase("acronym, lower", "url", "ורל"),
        NameCase("lower acronym, Capitalized", "Url", "״ורל"),
        NameCase("acronym first", "URLSession", "ור״ל־זיצונג"),
        NameCase("lower acronym first", "urlSession", "ורל־זיצונג"),
        NameCase("acronym last", "baseURL", "באזע־ור״ל"),
        NameCase("lower acronym last", "baseUrl", "באזע־ורל"),
        NameCase("acronym inside", "isHTTPSOnly", "איז־הטטפ״ס־בלויז"),
        NameCase("acronym alone", "HTTPS", "הטטפ״ס"),
        NameCase("acronym between words", "sessionURLData", "זיצונג־ור״ל־דאטן"),
        NameCase("keyword word", "func", "\u{05E4}\u{05BF}ונקציע"),
        // Beyond the plan's list: more shapes of the same rules.
        NameCase("Capitalized keyword word", "Func", "״\u{05E4}\u{05BF}ונקציע"),
        NameCase("pointed word with a ligature", "timeData", "צ\u{05F2}\u{05B7}ט־דאטן"),
        NameCase("pointed word with a ligature, Capitalized", "Time", "״צ\u{05F2}\u{05B7}ט"),
        NameCase("ligature word", "week", "\u{05F0}\u{05D0}\u{05B8}ך"),
        NameCase("single capital after a word", "dataD", "דאטן־ד"),
        NameCase("digit between a word and a capital", "Data2D", "״דאטן2־ד"),
        NameCase("digit between words", "net2Data", "נעץ2־דאטן"),
        NameCase("underscores on both sides", "_data_", "_דאטן_"),
        NameCase("acronym, then snake_case", "URL_data", "ור״ל_דאטן"),
        NameCase("word then acronym, Capitalized", "DataURL", "״דאטן־ור״ל"),
        NameCase("acronym inside, two words after", "isURLEmpty", "איז־ור״ל־ליידיק"),
        NameCase("Capitalized lower acronym inside", "isUrl", "איז־ורל"),
        NameCase("trailing digits after an acronym", "URL2", "ור״ל2"),
        NameCase("trailing digits after a lower word", "data2", "דאטן2"),
        NameCase("double underscore between words", "data__session", "דאטן__זיצונג"),
    ]

    @Test("English -> Yiddish -> English is identical", arguments: roundTripCases)
    func roundTrip(_ c: NameCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let toYiddish = converter.toYiddish(c.english)
        expectScalars(toYiddish.text, c.yiddish, "toYiddish(\(c.english))")
        #expect(toYiddish.issues.isEmpty, "toYiddish(\(c.english)) issues: \(toYiddish.issues.map { fp($0) })")
        // The intermediate Yiddish converts back to exactly the original, byte for byte.
        let back = converter.toEnglish(toYiddish.text)
        expectScalars(back.text, c.english, "toEnglish(toYiddish(\(c.english)))")
        #expect(back.issues.isEmpty, "toEnglish issues: \(back.issues.map { fp($0) })")
        // And the expected Yiddish, typed out in the test, converts back as well.
        let fromExpected = converter.toEnglish(c.yiddish)
        expectScalars(fromExpected.text, c.english, "toEnglish(expected Yiddish of \(c.english))")
        #expect(fromExpected.issues.isEmpty)
    }

    @Test func listCoversEveryRequiredCategory() {
        let names = Set(Self.roundTripCases.map(\.english))
        // lower case, Capitalized, several humps, leading underscore, snake_case, digits,
        // upper-case and lower-case acronyms.
        for required in [
            "data", "Data", "netSessionData", "_storage", "user_name", "base64Encoded", "URL", "url",
            "URLSession", "urlSession", "baseURL", "baseUrl", "isHTTPSOnly",
        ] {
            #expect(names.contains(required), "\(required) missing from the list")
        }
        #expect(Self.roundTripCases.count >= 31)
    }

    // MARK: 5b. Words with no entry stay English and are reported

    static let untranslatedCases: [UntranslatedCase] = [
        UntranslatedCase(english: "fooSession", yiddish: "foo־זיצונג", words: ["foo"]),
        UntranslatedCase(english: "fooData", yiddish: "foo־דאטן", words: ["foo"]),
        UntranslatedCase(english: "FooBar", yiddish: "FooBar", words: ["Foo", "Bar"]),
        UntranslatedCase(english: "dataFOO", yiddish: "דאטן־FOO", words: ["FOO"]),
        UntranslatedCase(english: "foo2data", yiddish: "foo2דאטן", words: ["foo"]),
        UntranslatedCase(english: "foo2Data", yiddish: "foo2־דאטן", words: ["foo"]),
        UntranslatedCase(english: "HTTPData", yiddish: "HTTP־דאטן", words: ["HTTP"]),
        // Beyond the plan's list.
        UntranslatedCase(english: "FooData", yiddish: "Foo־דאטן", words: ["Foo"]),
        UntranslatedCase(english: "fooBar", yiddish: "fooBar", words: ["foo", "Bar"]),
        UntranslatedCase(english: "foo", yiddish: "foo", words: ["foo"]),
        UntranslatedCase(english: "_foo", yiddish: "_foo", words: ["foo"]),
        UntranslatedCase(english: "foo_data", yiddish: "foo_דאטן", words: ["foo"]),
        UntranslatedCase(english: "HTTP", yiddish: "HTTP", words: ["HTTP"]),
        UntranslatedCase(english: "dataFooSession", yiddish: "דאטן־Foo־זיצונג", words: ["Foo"]),
        UntranslatedCase(english: "fooBarData", yiddish: "fooBar־דאטן", words: ["foo", "Bar"]),
    ]

    @Test("an unknown word stays English and is reported; the name still round-trips", arguments: untranslatedCases)
    func untranslated(_ c: UntranslatedCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toYiddish(c.english)
        let expected = NameConversion(text: c.yiddish, issues: c.words.map { .untranslated(word: $0) })
        #expect(fp(result) == fp(expected))
        // Latin is already English: the way back reports nothing and returns the original.
        let back = converter.toEnglish(result.text)
        #expect(fp(back) == fp(NameConversion(text: c.english, issues: [])))
    }

    @Test func aNameWithNoTranslatedWordComesBackByteIdentical() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        for name in ["FooBar", "foo", "_foo", "HTTP", "fooBar", "xyz_abc2", "Qux", "ABC"] {
            expectScalars(converter.toYiddish(name).text, name, "name with no translated word")
        }
    }

    // MARK: 5c. Ambiguity is reported, never guessed

    static let setAssign = ref(.canonical, canonicalFile, 24, "שטעלן", "set", "assign")
    static let setCollection = ref(.canonical, canonicalFile, 25, "סכום", "set", "collection")
    static let fromRef = ref(.canonical, canonicalFile, 22, "פון", "from")
    static let ofRef = ref(.canonical, canonicalFile, 23, "פון", "of")

    static let ambiguousCases: [AmbiguousCase] = [
        AmbiguousCase(english: "setData"), AmbiguousCase(english: "dataFrom"),
    ]

    @Test func ambiguousEnglishWordIsReported() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toYiddish("setData")
        let expected = NameConversion(
            text: "set־דאטן",
            issues: [.ambiguous(word: "set", candidates: [Self.setAssign, Self.setCollection])])
        #expect(fp(result) == fp(expected))
        let back = converter.toEnglish(result.text)
        #expect(fp(back) == fp(NameConversion(text: "setData", issues: [])))
    }

    @Test func ambiguousEnglishWordAloneIsReported() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toYiddish("set")
        let expected = NameConversion(
            text: "set", issues: [.ambiguous(word: "set", candidates: [Self.setAssign, Self.setCollection])])
        #expect(fp(result) == fp(expected))
    }

    @Test func englishWithOneEntryIsNotAmbiguousEvenIfTheYiddishIs() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toYiddish("dataFrom")
        #expect(fp(result) == fp(NameConversion(text: "דאטן־פון", issues: [])))
        let ofResult = converter.toYiddish("dataOf")
        #expect(fp(ofResult) == fp(NameConversion(text: "דאטן־פון", issues: [])))
    }

    @Test func ambiguousYiddishWordIsReported() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let back = converter.toEnglish("דאטן־פון")
        let expected = NameConversion(
            text: "data־פון", issues: [.ambiguous(word: "פון", candidates: [Self.fromRef, Self.ofRef])])
        #expect(fp(back) == fp(expected))
    }

    @Test func ambiguousYiddishWordAloneIsReported() throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let back = converter.toEnglish("פון")
        let expected = NameConversion(
            text: "פון", issues: [.ambiguous(word: "פון", candidates: [Self.fromRef, Self.ofRef])])
        #expect(fp(back) == fp(expected))
    }

    // MARK: 5d. Yiddish-side cases

    static let yiddishSideCases: [YiddishSideCase] = [
        YiddishSideCase(
            input: "״קראם", text: "״קראם", issues: [.untranslated(word: "קראם")],
            note: "candidate only: not used for translation"),
        YiddishSideCase(
            input: "״ור״ל", text: "״ור״ל", issues: [.untranslated(word: "ור״ל")],
            note: "gershayim before an acronym is never produced by toYiddish"),
        YiddishSideCase(
            input: "מאדול", text: "מאדול", issues: [.untranslated(word: "מאדול")],
            note: "entry without English"),
        YiddishSideCase(
            input: "קראם־זיצונג", text: "קראם־Session", issues: [.untranslated(word: "קראם")],
            note: "untranslated word keeps its maqaf; the next word is capitalized"),
        // Beyond the plan's list: the capitalization rules of toEnglish.
        YiddishSideCase(input: "דאטן־דאטן", text: "dataData", issues: [], note: "word after a maqaf is capitalized"),
        YiddishSideCase(input: "״דאטן־דאטן", text: "DataData", issues: [], note: "leading gershayim capitalizes the first word"),
        YiddishSideCase(input: "דאטן_דאטן", text: "data_data", issues: [], note: "underscore starts a new part: lower case"),
        YiddishSideCase(input: "דאטן_״דאטן", text: "data_Data", issues: [], note: "gershayim in the second part"),
        YiddishSideCase(input: "ורל־דאטן", text: "urlData", issues: [], note: "lower-case acronym word"),
        YiddishSideCase(input: "ור״ל־דאטן", text: "URLData", issues: [], note: "acronym first"),
        YiddishSideCase(input: "דאטן־ור״ל", text: "dataURL", issues: [], note: "acronym last"),
        YiddishSideCase(
            input: "זיצונג־קראם", text: "session־קראם", issues: [.untranslated(word: "קראם")],
            note: "untranslated word after a translated one: maqaf kept, nothing capitalized in Hebrew"),
        YiddishSideCase(
            input: "קראם_דאטן", text: "קראם_data", issues: [.untranslated(word: "קראם")],
            note: "untranslated word in the first part"),
        YiddishSideCase(
            input: "קראם־מאדול", text: "קראם־מאדול",
            issues: [.untranslated(word: "קראם"), .untranslated(word: "מאדול")],
            note: "two untranslated words keep their maqaf; issues in name order"),
        YiddishSideCase(input: "Foo", text: "Foo", issues: [], note: "Latin is copied and reports nothing"),
        YiddishSideCase(input: "foo2־דאטן", text: "foo2Data", issues: [], note: "Latin, digits, then a translated word"),
    ]

    @Test("Yiddish names with unknown, candidate or Yiddish-only words", arguments: yiddishSideCases)
    func yiddishSide(_ c: YiddishSideCase) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        let result = converter.toEnglish(c.input)
        #expect(fp(result) == fp(NameConversion(text: c.text, issues: c.issues)))
    }

    // MARK: 5e. Unsupported names come back unchanged

    static let unsupportedEnglish: [String] = ["", "caf\u{00E9}", "data-x", "data x", "דאטן", "$data", "data.x", "data\u{200B}"]

    static let unsupportedYiddish: [String] = [
        "", "־דאטן", "דאטן־", "דאטן־־זיצונג", "״", "״data", "דאטן״", "דאטן.x", "דאטן x",
        "״דאטן״", "״״דאטן", "דאטן־_זיצונג", "_־דאטן", "דאטן\u{200B}",
    ]

    @Test("toYiddish: unsupported names are returned unchanged", arguments: unsupportedEnglish)
    func unsupportedToYiddish(_ name: String) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        #expect(fp(converter.toYiddish(name)) == fp(NameConversion(text: name, issues: [.unsupportedName])))
    }

    @Test("toEnglish: unsupported names are returned unchanged", arguments: unsupportedYiddish)
    func unsupportedToEnglish(_ name: String) throws {
        let converter = NameConverter(lexicon: try W02.lexicon("words"))
        #expect(fp(converter.toEnglish(name)) == fp(NameConversion(text: name, issues: [.unsupportedName])))
    }
}
