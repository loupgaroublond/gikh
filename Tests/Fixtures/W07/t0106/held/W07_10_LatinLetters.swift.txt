// Task 0106, F7 (evidence/W07/review.md): a generated name containing a Latin letter is refused. Mode B is 100%
// Yiddish, but `LexiconCheck.yiddishWords(of:)` skips Latin letters by design ("Latin letters ... are not words",
// locked in W02_8_LexiconCheck: `ורל־Foo` has the one word `ורל`), so a manifest name `מיטל־middle` passes
// check W07.4 today. The refusal sits in `gikh bridge --lexicon-check` (W07.4's tool), which reads dictionaries
// 2 and 5 exactly as they ship; this test pins the library function it uses.
//
// HELD: this file needs a declaration that does not exist yet. Activation, with the fix:
//   cp Tests/Fixtures/W07/t0106/held/W07_10_LatinLetters.swift.txt Tests/GikhCoreTests/W07_10_LatinLetters.swift
//
// The API it assumes (Sources/GikhCore/LexiconCheck.swift):
//
//   extension LexiconCheck {
//       /// Every entry whose `yiddish` signature contains a Latin letter, in input order, each entry once.
//       /// The base name and every argument label are read; `_` and digits are not letters. The base name
//       /// `subscript` of an entry whose English base name is also `subscript` is Swift's keyword and is not
//       /// read (its labels are). A Latin letter is a scalar in: U+0041–005A, U+0061–007A, U+00AA, U+00BA,
//       /// U+00C0–024F except U+00D7 and U+00F7, U+0250–02AF, U+1D00–1DBF, U+1E00–1EFF, U+2C60–2C7F,
//       /// U+A720–A7FF, U+AB30–AB6F, U+FB00–FB06, U+FF21–FF3A, U+FF41–FF5A.
//       public static func namesWithLatinLetters(in entries: [DictionaryEntry]) -> [DictionaryEntry]
//   }
//
// and that `gikh bridge --lexicon-check` exits 1 when the function returns any entry, printing one line per
// entry that contains the entry's Yiddish signature text (check W07.10 runs that on a tampered copy).

import Testing
import GikhCore

@Suite struct W07_10_LatinLetters {

    static func entry(_ namespace: String, _ english: String, _ yiddish: String, line: Int) throws -> DictionaryEntry {
        DictionaryEntry(
            dictionary: .bibliotek, namespace: Namespace(namespace), english: try W07.sig(english),
            yiddish: try W07.sig(yiddish), location: SourceLocation(file: "manifest.yaml", line: line))
    }

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let english: String
        let yiddish: String
        let refused: Bool
        var testDescription: String { "\(refused ? "refused" : "accepted"): \(why)" }
    }

    static let cases: [Case] = [
        // Refused.
        Case(why: "the reviewer's name, an English word after a maqaf", english: "midX", yiddish: "מיטל־middle", refused: true),
        Case(why: "one ASCII letter", english: "x", yiddish: "x", refused: true),
        Case(why: "one ASCII letter inside a word", english: "make(value:)", yiddish: "מאxך(ווערט:)", refused: true),
        Case(why: "a Latin label", english: "make(value:)", yiddish: "מאך(value:)", refused: true),
        Case(why: "an accented Latin letter (U+00E9)", english: "make", yiddish: "מאך\u{00E9}", refused: true),
        Case(why: "a fullwidth Latin letter (U+FF4D)", english: "make", yiddish: "מאך\u{FF4D}", refused: true),
        Case(why: "a Latin ligature (U+FB01)", english: "make", yiddish: "מאך\u{FB01}", refused: true),
        Case(why: "subscript as the base name of a non-subscript", english: "item(_:)", yiddish: "subscript(_:)", refused: true),
        Case(why: "a Latin label of a subscript", english: "subscript(_:default:)", yiddish: "subscript(_:default:)",
             refused: true),
        Case(why: "a type name with a Latin letter", english: "Box", yiddish: "\u{05F4}קעסטלB", refused: true),
        // Accepted.
        Case(why: "Hebrew letters, maqaf and a leading gershayim", english: "Box", yiddish: "\u{05F4}קעסטל־קראם", refused: false),
        Case(why: "an acronym's gershayim, digits and underscore", english: "url2", yiddish: "ור\u{05F4}ל_2", refused: false),
        Case(why: "an initializer (empty base name) with Yiddish labels", english: "init(value:)", yiddish: "(ווערט:)",
             refused: false),
        Case(why: "unlabelled parameters", english: "make(_:_:)", yiddish: "מאך(_:_:)", refused: false),
        Case(why: "the keyword subscript of a subscript (Dictionary.subscript(_:default:))", english: "subscript(_:default:)",
             yiddish: "subscript(_:געוויינטלעך:)", refused: false),
        Case(why: "pointed letters (patah, dagesh, rafe)", english: "make",
             yiddish: "מא\u{05B7}ך\u{05BC}\u{05BF}", refused: false),
        Case(why: "the multiplication sign is not a letter (U+00D7)", english: "times", yiddish: "מאל\u{00D7}", refused: false),
    ]

    @Test(arguments: cases)
    func aYiddishNameWithALatinLetterIsRefused(_ c: Case) throws {
        let e = try Self.entry("Kit.Box", c.english, c.yiddish, line: 7)
        let found = LexiconCheck.namesWithLatinLetters(in: [e])
        #expect(found.map { fp($0) } == (c.refused ? [fp(e)] : []), "\(c.why)")
    }

    @Test func entriesAreListedOnceInInputOrderAcrossDictionaries() throws {
        let a = try Self.entry("Kit.Box", "midX", "מיטל־middle", line: 3)
        let b = try Self.entry("Kit.Box", "count", "צאל", line: 4)
        let c = try Self.entry("Kit.Box", "make(value:)", "makeך(value:)", line: 5)  // two Latin parts: once
        let d = DictionaryEntry(
            dictionary: .macrosAndSelectors, namespace: Namespace("SwiftData"), english: try W07.sig("Model"),
            yiddish: try W07.sig("\u{05F4}Model"), location: SourceLocation(file: "macros-and-selectors.yaml", line: 9))
        let module = DictionaryEntry(
            dictionary: .bibliotek, namespace: BibliotekDictionary.moduleNamespace, english: try W07.sig("Kit"),
            yiddish: try W07.sig("\u{05F4}קיטKit"), location: SourceLocation(file: "manifest.yaml", line: 1))
        let found = LexiconCheck.namesWithLatinLetters(in: [d, a, b, c, module])
        #expect(found.map { fp($0) } == [d, a, c, module].map { fp($0) })
        #expect(LexiconCheck.namesWithLatinLetters(in: []).isEmpty)
    }

    @Test func theMissingWordCheckIsUnchanged() throws {
        // The new refusal is separate: `yiddishWords(of:)` still skips Latin letters (W02_8 locks it).
        let words = LexiconCheck.yiddishWords(of: try W07.sig("מיטל־middle"))
        #expect(words.map { fp($0) } == [fp("מיטל")])
    }
}
