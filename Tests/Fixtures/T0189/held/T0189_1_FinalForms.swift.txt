// Task 0189, ruling A5 (D-0144 item 1): the last letter of a word takes its final form by default;
// a lexicon entry may be marked as non-final on purpose; the lexicon check accepts a marked entry
// and refuses an unmarked word that ends in a non-final form of ך ם ן ף ץ; `gikh fmt` rewrites a
// word's last letter to the form its official spelling has, in both directions, and gives a word
// that is in no lexicon the final form; `gikh verify` reports it.
//
// This reverses D-0035 item 3 and docs/fmt-and-verify.md §3.5 ("`fmt` does not apply final forms").
//
// Measured on `9d82ac23` (evidence/W09/0189-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0189_1_FinalForms {

    /// Made-up words, each ending in a final letter: ך ם ן ף ץ.
    static let madeUp = ["שטאך", "דרעם", "בלאן", "גרעף", "גלאץ"]

    /// A made-up word (final letter) for each letter the lexicon tests mark; a bare פ at the end
    /// of a word is left out of the marked cases: task 0187 keeps an unpointed פ out of the lexicon.
    static let markable = ["שטאך", "דרעם", "בלאן", "גלאץ"]

    static func letWord() throws -> String { try #require(KeywordTable.compiled.yiddish(forEnglish: "let")) }

    /// `gikh fmt` on `text` as the file `x.gikh`; the result and the file's text afterwards.
    static func fmt(_ text: String) throws -> (result: W08R.ProcessResult, text: String) {
        let work = try T0189.work("fmt")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(text, work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["fmt", "x.gikh"], in: work)
        return (result, try T0189.text(work.appending(path: "x.gikh")))
    }

    // MARK: The lexicon check

    @Test(arguments: markable + ["ק\u{05F4}ם"])
    func theLexiconCheckAcceptsAnEntryMarkedNonFinal(word: String) throws {
        let nonFinal = try T0189.withNonFinalLastLetter(word)
        let english = word.unicodeScalars.contains { $0.value == 0x05F4 } ? "KM" : "word"
        let suggested = [T0189.entry("אבג", "first"), T0189.entry(nonFinal, english, T0189.nonFinalMark)]
        let result = try T0189.check(suggested: suggested)
        #expect(result.status == 0, "\(result)")
        // The entry keeps its spelling: nothing turns the last letter into its final form.
        let lexicon = try T0189.loadLexicon(suggested: suggested)
        let entries = lexicon.entries(english: english)
        #expect(entries.count == 1)
        if let entry = entries.first { expectScalars(entry.yiddish, nonFinal, "the marked entry") }
    }

    @Test func nameConversionWritesAMarkedEntryAsItIsSpelled() throws {
        // `KM` is ק״מ and `km` is קמ, both non-final on purpose; `count` is מנין, by the default.
        let km = "ק\u{05F4}מ"
        let lexicon = try T0189.loadLexicon(suggested: [
            T0189.entry(km, "KM", T0189.nonFinalMark),
            T0189.entry("קמ", "km", T0189.nonFinalMark),
            T0189.entry("מנין", "count"),
        ])
        let converter = NameConverter(lexicon: lexicon)
        let cases: [(english: String, yiddish: String)] = [
            ("KM", km),
            ("km", "קמ"),
            // Before a maqaf, where an unmarked word takes its final form too.
            ("kmCount", "קמ" + T0189.maqaf + "מנין"),
            ("countKM", "מנין" + T0189.maqaf + km),
            ("KMCount", km + T0189.maqaf + "מנין"),
        ]
        for c in cases {
            let there = converter.toYiddish(c.english)
            expectScalars(there.text, c.yiddish, "toYiddish(\(c.english))")
            #expect(there.issues.isEmpty, "toYiddish(\(c.english)): \(there.issues)")
            let back = converter.toEnglish(c.yiddish)
            expectScalars(back.text, c.english, "toEnglish of \(c.english)'s name")
            #expect(back.issues.isEmpty, "toEnglish of \(c.english)'s name: \(back.issues)")
        }
    }

    // MARK: fmt, towards the final form

    @Test func fmtGivesAWordInNoLexiconItsFinalForm() throws {
        var typed: [String] = []
        var official: [String] = []
        for word in Self.madeUp {
            try T0189.requireFree(word)
            try T0189.requireFree(try T0189.withNonFinalLastLetter(word))
            typed.append(try T0189.withNonFinalLastLetter(word))
            official.append(word)
        }
        let letWord = try Self.letWord()
        // Each word alone; two words joined by a maqaf (both are word ends); a capitalized name;
        // a use of the first name.
        func file(_ w: [String]) -> String {
            var lines = w.map { "\(letWord) \($0) = 1\n" }
            lines.append("\(letWord) \(w[0])\(T0189.maqaf)\(w[4]) = \(w[2])\n")
            lines.append("\(letWord) \(T0189.gershayim)\(w[1])\(T0189.maqaf)\(w[3]) = \(w[0])\n")
            return lines.joined()
        }
        let expected = try Self.fmt(file(official))
        try #require(expected.result.status == 0, "fmt of the file in official form: \(expected.result)")
        try #require(T0189.same(T0189.bare(expected.text), file(official)), "fmt changed a word of the official file")

        let got = try Self.fmt(file(typed))
        #expect(got.result.status == 0, "\(got.result)")
        expectScalars(T0189.bare(got.text), file(official), "the file after fmt, without markers:")
        #expect(Array(got.text.utf8) == Array(expected.text.utf8), "fmt of the typed file is not fmt of the official file")
        // Formatting the result again changes nothing.
        let again = try Self.fmt(got.text)
        #expect(Array(again.text.utf8) == Array(got.text.utf8), "fmt is not idempotent on its own result")
    }

    @Test func fmtGivesAnAcronymInNoLexiconItsFinalForm() throws {
        // אב״מ: "this holds for every word, not only acronyms"; in no lexicon, so the default.
        let typed = "אב\u{05F4}מ"
        let official = "אב\u{05F4}ם"
        try T0189.requireFree(typed)
        try T0189.requireFree(official)
        let letWord = try Self.letWord()
        let got = try Self.fmt("\(letWord) \(typed) = 1\n")
        #expect(got.result.status == 0, "\(got.result)")
        expectScalars(T0189.bare(got.text), "\(letWord) \(official) = 1\n", "the file after fmt, without markers:")
    }

    /// For each final letter, the first word of the real lexicon that ends in it, is no keyword's
    /// word and is the only word of its English.
    static func lexiconWordsEndingInEachFinalLetter() throws -> [String] {
        let lexicon = try T0189.realLexicon()
        var found: [String] = []
        for final in T0189.nonFinalOfFinal.keys.sorted() {
            let entry = lexicon.entries.first { entry in
                guard !entry.keyword, entry.yiddish.unicodeScalars.last?.value == final,
                    !entry.yiddish.unicodeScalars.contains(where: { $0.value == 0x05F4 || $0.value == 0x05BE }),
                    KeywordTable.compiled.english(forYiddish: entry.yiddish) == nil
                else { return false }
                return true
            }
            found.append(try #require(entry, "no lexicon word ends in U+\(String(final, radix: 16, uppercase: true))").yiddish)
        }
        return found
    }

    @Test func fmtRewritesALexiconWordTypedWithANonFinalLastLetter() throws {
        let words = try Self.lexiconWordsEndingInEachFinalLetter()
        #expect(words.count == 5)
        let letWord = try Self.letWord()
        func file(_ w: [String]) -> String { w.map { "\(letWord) \($0) = 1\n" }.joined() }
        let typed = try words.map { try T0189.withNonFinalLastLetter($0) }
        let got = try Self.fmt(file(typed))
        #expect(got.result.status == 0, "\(got.result)")
        expectScalars(T0189.bare(got.text), file(words), "the file after fmt, without markers:")
    }

    // MARK: fmt, towards the non-final form

    @Test func fmtRewritesAWordToItsOfficialNonFinalSpelling() throws {
        // The spelling table is generated from a lexicon in which `KM` is ק״מ and `km` is קמ, both
        // marked; `count` is מנין. The text types all three the other way round.
        let km = "ק\u{05F4}מ"
        let kmFinal = "ק\u{05F4}ם"
        let lexicon = try T0189.loadLexicon(suggested: [
            T0189.entry(km, "KM", T0189.nonFinalMark),
            T0189.entry("קמ", "km", T0189.nonFinalMark),
            T0189.entry("מנין", "count"),
        ])
        let spellings = SpellingTable.generate(from: lexicon)
        let keywords = try KeywordTable(rows: [])
        let typed = "קם\(T0189.maqaf)מנינ = \(kmFinal)\nקם = \(kmFinal)\(T0189.maqaf)מנינ\n"
        let official = "קמ\(T0189.maqaf)מנין = \(km)\nקמ = \(km)\(T0189.maqaf)מנין\n"
        let got = try ModeBFormatter.format(typed, spellings: spellings, keywords: keywords)
        expectScalars(T0189.bare(got.text), official, "fmt of the typed text, without markers:")
        // The official text is left as it is, and so is fmt's own result.
        let same = try ModeBFormatter.format(official, spellings: spellings, keywords: keywords)
        expectScalars(T0189.bare(same.text), official, "fmt of the official text, without markers:")
        let again = try ModeBFormatter.format(got.text, spellings: spellings, keywords: keywords)
        #expect(Array(again.text.utf8) == Array(got.text.utf8), "fmt is not idempotent on its own result")
    }

    // MARK: verify

    @Test func verifyReportsANonFinalLastLetter() throws {
        let word = Self.madeUp[2]
        let typed = try T0189.withNonFinalLastLetter(word)
        try T0189.requireFree(word)
        try T0189.requireFree(typed)
        let letWord = try Self.letWord()
        // The file in fmt form, then the last letter of the name on line 2 made non-final.
        let official = try Self.fmt("\(letWord) אבג = 1\n\(letWord) \(word) = 2\n")
        try #require(official.result.status == 0, "\(official.result)")
        var scalars = T0189.values(official.text)
        let finalLetter = try #require(T0189.values(word).last)
        let last = try #require(scalars.lastIndex(of: finalLetter))
        scalars[last] = try #require(T0189.values(typed).last)
        let work = try T0189.work("verify")
        defer { try? FileManager.default.removeItem(at: work) }

        try T0189.write(official.text, work.appending(path: "good.gikh"))
        let good = try W08R.gikh(["verify", "good.gikh"], in: work)
        try #require(good.status == 0, "the file in fmt form: \(good)")

        try T0189.write(T0189.string(scalars), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["verify", "x.gikh"], in: work)
        #expect(result.status == 1, "\(result)")
        #expect(
            result.standardOutput.split(separator: "\n").contains { $0.hasPrefix("x.gikh:2:") },
            "no problem on line 2: \(result)")
    }

    // MARK: Controls (pass on 9d82ac23)

    /// A word that ends in a bare כ מ נ פ צ and is not marked is refused, with its line.
    @Test(arguments: madeUp)
    func control_theLexiconCheckRefusesAnUnmarkedNonFinalLastLetter(word: String) throws {
        let nonFinal = try T0189.withNonFinalLastLetter(word)
        let result = try T0189.check(suggested: [T0189.entry("אבג", "first"), T0189.entry(nonFinal, "word")])
        #expect(result.status == 1, "\(result)")
        #expect(T0189.names(result.standardOutput + result.standardError, file: "suggested.yaml", line: 5), "\(result)")
    }

    /// The mark speaks of the last letter only: a final letter inside the word is still refused.
    /// (Passes today because the key is unknown; afterwards it keeps the mark from switching the
    /// whole final-form rule off.)
    @Test(arguments: ["שטאךל", "דרעםע", "בלאןס", "גלאץק"])
    func control_theMarkDoesNotExcuseAFinalLetterInsideTheWord(word: String) throws {
        let nonFinal = try T0189.withNonFinalLastLetter(word + "ן")
        let result = try T0189.check(suggested: [T0189.entry(nonFinal, "word", T0189.nonFinalMark)])
        #expect(result.status == 1, "\(result)")
    }

    /// A last letter that carries a point has no final form and is never changed (LF §2.4).
    @Test func control_fmtLeavesALastLetterThatCarriesAPoint() throws {
        let words = ["גראפ\u{05BC}", "גראפ\u{05BF}", "גראכ\u{05BC}"]
        for word in words { try T0189.requireFree(word) }
        let letWord = try Self.letWord()
        let text = words.map { "\(letWord) \($0) = 1\n" }.joined()
        let got = try Self.fmt(text)
        #expect(got.result.status == 0, "\(got.result)")
        expectScalars(T0189.bare(got.text), text, "the file after fmt, without markers:")
    }

    /// The made-up words are what the comments say: each ends in a different final letter.
    @Test func control_theMadeUpWordsEndInTheFiveFinalLetters() {
        #expect(Self.madeUp.compactMap { $0.unicodeScalars.last?.value } == [0x05DA, 0x05DD, 0x05DF, 0x05E3, 0x05E5])
        #expect(Self.madeUp.allSatisfy { $0.unicodeScalars.allSatisfy { (0x05D0...0x05EA).contains($0.value) } })
    }
}
