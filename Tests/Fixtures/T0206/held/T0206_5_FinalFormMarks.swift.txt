// Task 0206: tests for three surviving mutants of evidence/W09/0189-review.md §3, all on ruling A5
// (D-0144 item 1; D-0156 items 2 and 3). Every test here passes on b4c200c2 (they are all
// `control_…`); each group names the mutant it kills (evidence/W09/0206-mutation-run.md).
//
// - m04: the mark `non-final: true` accepted on a word with no bare last letter.
// - m06: `LexiconCheck.nonFinalClashes` finds nothing.
// - m07: a keyword's word typed with a non-final last letter is reported, not rewritten (choice 3
//   of the lane: it is rewritten to the keyword).

import Foundation
import GikhCore
import Testing

@Suite struct T0206_5_FinalFormMarks {

    // MARK: m04: the mark says something only on a bare כ מ נ פ צ

    /// Words whose last letter is no bare כ מ נ פ צ: an ordinary letter, a pointed פּ, פֿ and כּ
    /// (a letter that carries a point has no final form), and another ordinary letter.
    static let unmarkable = ["אבג", "גראפ\u{05BC}", "גראפ\u{05BF}", "גראכ\u{05BC}", "הוזח"]

    @Test(arguments: unmarkable)
    func control_theMarkIsRefusedOnAWordWithNoBareLastLetter(word: String) throws {
        let marked = [T0189.entry("טיל", "first"), T0189.entry(word, "word", T0189.nonFinalMark)]
        let result = try T0189.check(suggested: marked)
        #expect(result.status == 1, "\(result)")
        #expect(T0189.names(result.standardOutput + result.standardError, file: "suggested.yaml", line: 5), "\(result)")
        #expect(throws: (any Error).self) { try T0189.loadLexicon(suggested: marked) }
        // The same word without the mark is an entry like any other: the mark is what is refused.
        let plain = try T0189.check(suggested: [T0189.entry("טיל", "first"), T0189.entry(word, "word")])
        #expect(plain.status == 0, "\(plain)")
    }

    /// A word that ends in a final letter cannot carry the mark either.
    @Test(arguments: T0189_1_FinalForms.madeUp)
    func control_theMarkIsRefusedOnAWordThatEndsInAFinalLetter(word: String) throws {
        let result = try T0189.check(suggested: [T0189.entry("טיל", "first"), T0189.entry(word, "word", T0189.nonFinalMark)])
        #expect(result.status == 1, "\(result)")
        #expect(T0189.names(result.standardOutput + result.standardError, file: "suggested.yaml", line: 5), "\(result)")
    }

    // MARK: m06: a marked entry whose final typing is another entry's spelling

    /// `km` is קמ, marked; typed with a final letter it is קם. The other entry, on line 5, holds
    /// that spelling as its word, as a word of a compound, or as a variant.
    static let clashes: [(name: String, other: String)] = [
        ("another entry's word", T0189.entry("קם", "rise")),
        ("the first word of a compound", T0189.entry("קם\u{05BE}טיל", "uprise")),
        ("the last word of a compound", T0189.entry("טיל\u{05BE}קם", "arise")),
        ("a variant", T0189.entry("קום", "rise", "variants: [קם]")),
    ]

    @Test(arguments: clashes.indices)
    func control_theLexiconCheckRefusesAMarkedEntryWhoseFinalTypingIsAnotherSpelling(index: Int) throws {
        let clash = Self.clashes[index]
        let km = T0189.entry("קמ", "km", T0189.nonFinalMark)
        for (suggested, canonical) in [([km, clash.other], [String]()), ([clash.other, km], []), ([km], [clash.other])] {
            let result = try T0189.check(canonical: canonical, suggested: suggested)
            #expect(result.status == 1, "\(clash.name): \(result)")
            let output = result.standardOutput + result.standardError
            #expect(
                T0189.names(output, file: "suggested.yaml", line: 4) || T0189.names(output, file: "suggested.yaml", line: 5)
                    || T0189.names(output, file: "canonical.yaml", line: 4),
                "\(clash.name): no entry is named: \(result)")
            #expect(!T0189.contains(output, "no conflicts"), "\(clash.name): \(result)")
        }
        // Each entry alone passes: the clash is what is refused.
        for alone in [km, clash.other] {
            let result = try T0189.check(suggested: [alone])
            #expect(result.status == 0, "\(clash.name): \(result)")
        }
        // And so does the pair when the first entry is not marked non-final but spelled another way.
        let apart = try T0189.check(suggested: [T0189.entry("קמט", "km"), clash.other])
        #expect(apart.status == 0, "\(clash.name): \(apart)")
    }

    // MARK: m07: a keyword typed with a non-final last letter becomes the keyword

    /// Every row of the compiled keyword table whose word ends in a final letter, with that letter
    /// typed non-final.
    static func keywordTypings() -> [(english: String, official: String, typed: String)] {
        KeywordTable.compiled.rows.compactMap { row in
            let v = T0189.values(row.yiddish)
            guard let last = v.last, let nonFinal = T0189.nonFinalOfFinal[last] else { return nil }
            return (row.english, row.yiddish, T0189.string(Array(v.dropLast()) + [nonFinal]))
        }
    }

    @Test func control_theFormatterRewritesEveryKeywordTypedNonFinal() throws {
        let typings = Self.keywordTypings()
        #expect(typings.count >= 5, "few keywords end in a final letter: \(typings.map(\.english))")
        #expect(typings.contains { $0.english == "in" })
        #expect(typings.contains { $0.english.unicodeScalars.first == "#" }, "no # keyword ends in a final letter")
        for typing in typings {
            let official = try ModeBFormatter.format("\(typing.official) אבג\n", spellings: .compiled, keywords: .compiled)
            let got = try ModeBFormatter.format("\(typing.typed) אבג\n", spellings: .compiled, keywords: .compiled)
            #expect(
                Array(got.text.utf8) == Array(official.text.utf8),
                "\(typing.english): the non-final typing is not rewritten to the keyword: \(T0189.values(got.text).map(T0206.hex))")
            expectScalars(T0189.bare(got.text), "\(typing.official) אבג\n", "\(typing.english): after fmt, without markers:")
            #expect(got.keywordVariants.isEmpty, "\(typing.english): reported as a keyword variant: \(got.keywordVariants)")
        }
    }

    /// Through the command: a loop whose `in` is typed non-final is formatted to the same bytes as
    /// the loop typed right, nothing is said, `verify` is clean, and the program runs.
    @Test func control_fmtRewritesAKeywordTypedNonFinalAndTheProgramRuns() throws {
        let work = try T0206.work("keyword")
        defer { try? FileManager.default.removeItem(at: work) }
        let forWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "for"))
        let inWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "in"))
        let typedIn = try T0189.withNonFinalLastLetter(inWord)
        func file(_ word: String) throws -> String { "\(forWord) הוז \(word) [1, 2] {\n    \(try T0206.printWord())(הוז)\n}\n" }
        let expected = try T0206.official(try file(inWord))
        try T0189.write(try file(typedIn), work.appending(path: "x.gikh"))
        let got = try W08R.gikh(["fmt", "x.gikh"], in: work)
        #expect(got.status == 0, "\(got)")
        #expect(got.standardError.isEmpty, "\(got)")
        #expect(try T0189.bytes(work.appending(path: "x.gikh")) == Array(expected.utf8), "the file after fmt is not fmt of the loop typed right")
        let verified = try W08R.gikh(["verify", "x.gikh"], in: work)
        #expect(verified.status == 0, "\(verified)")
        if let printed = try T0189.gikhPrints("x.gikh", in: work, "the loop") {
            expectScalars(printed, "1\n2\n", "the program prints")
        }
    }
}
