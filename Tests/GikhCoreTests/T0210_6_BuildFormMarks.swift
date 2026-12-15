// Task 0210: the marks in the build's last-letter check (D-0158 item 1; choice 4 of
// evidence/W09/0206-impl-report.md), which the second review found untested
// (evidence/W09/0206-review.md §3, m16 and m17).
//
// An entry marked `non-final: true` is in official form as it is spelled: the build takes it and
// refuses the same word typed with a final letter, naming the entry's spelling. The compiled
// lexicon marks no entry and no command reads a mark from a fixture lexicon, so this goes through
// `BuildForm.firstWordNotInFinalForm(_:marks:)` (the function the three build commands call) with
// the spelling table generated from a fixture lexicon, as the function's `marks:` is meant for.
//
// Both tests pass on the reviewed tree. m16: the check does not excuse a marked entry. m17: the
// check accepts a marked entry's word typed with a final letter.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_6_BuildFormMarks {

    /// The fixture lexicon marks `km` (two letters, ends in a bare mem) and `abgrep` (a compound
    /// whose last word ends in a bare pe); `count` is an ordinary word.
    static let km = "קמ"
    static let kmFinal = "קם"
    static let grep = "גרעפ"
    static let grepFinal = "גרעף"
    static let count = "מנין"

    static func marks() throws -> SpellingTable {
        let lexicon = try T0189.loadLexicon(suggested: [
            T0189.entry(km, "km", T0189.nonFinalMark),
            T0189.entry("אב" + T0189.maqaf + grep, "abgrep", T0189.nonFinalMark),
            T0189.entry(count, "count"),
        ])
        return SpellingTable.generate(from: lexicon)
    }

    /// One line `<let> <name> = 1` in `fmt` form (formatted with the marks, so the name stays as
    /// typed where it is official; otherwise the official line with the name put back as typed).
    static func line(_ name: String, officially official: String, marks: SpellingTable) throws -> String {
        let letWord = try T0206.letWord()
        let formatted = try ModeBFormatter.format("\(letWord) \(official) = 1\n", spellings: marks, keywords: .compiled).text
        try #require(T0189.contains(formatted, official), "fmt changed the official name \(official)")
        return T0206.replacing(official, with: name, in: formatted)
    }

    /// m16. The marked words as their entries spell them, alone, in a longer name (first, last,
    /// both), capitalized and in backticks: nothing is refused with the lexicon's marks. With the
    /// compiled table, which marks none of them, each is refused: the excuse is the mark.
    @Test func control_theBuildCheckTakesAMarkedEntrysWordAsItIsSpelled() throws {
        let marks = try Self.marks()
        let m = T0189.maqaf
        let names = [
            Self.km, Self.km + m + Self.km, Self.count + m + Self.km, Self.km + m + Self.count, T0189.gershayim + Self.km,
            "`" + Self.km + "`", "אב" + m + Self.grep, Self.grep, Self.count + m + Self.grep,
        ]
        for name in names {
            let text = try Self.line(name, officially: name, marks: marks)
            let found = try BuildForm.firstWordNotInFinalForm(text, marks: marks)
            #expect(found == nil, "\(name): refused with the marks: \(String(describing: found))")
            let unmarked = try BuildForm.firstWordNotInFinalForm(text, marks: .compiled)
            #expect(unmarked != nil, "\(name): taken without the marks")
        }
        // An ordinary word typed non-final is refused with the marks as without them.
        let ordinary = try Self.line("בלאנ", officially: "בלאן", marks: marks)
        let found = try #require(try BuildForm.firstWordNotInFinalForm(ordinary, marks: marks), "a word typed non-final is taken")
        expectScalars(found.written, "בלאנ", "the word refused")
        expectScalars(found.official, "בלאן", "its official form")
    }

    /// m17. A marked entry's word typed with a final letter is not in its official form: refused at
    /// the word, and the official form named is the entry's spelling. With the compiled table the
    /// same text is taken (the final letter is then the official form).
    @Test func control_theBuildCheckRefusesAMarkedEntrysWordTypedWithAFinalLetter() throws {
        let marks = try Self.marks()
        let m = T0189.maqaf
        let cases: [(typed: String, official: String, word: String, officialWord: String)] = [
            (Self.kmFinal, Self.km, Self.kmFinal, Self.km),
            (Self.count + m + Self.kmFinal, Self.count + m + Self.km, Self.kmFinal, Self.km),
            (Self.kmFinal + m + Self.count, Self.km + m + Self.count, Self.kmFinal, Self.km),
            ("`" + Self.kmFinal + "`", "`" + Self.km + "`", Self.kmFinal, Self.km),
            ("אב" + m + Self.grepFinal, "אב" + m + Self.grep, Self.grepFinal, Self.grep),
        ]
        for c in cases {
            let text = try Self.line(c.typed, officially: c.official, marks: marks)
            guard let found = try BuildForm.firstWordNotInFinalForm(text, marks: marks) else {
                Issue.record("\(c.typed): taken with the marks")
                continue
            }
            expectScalars(found.written, c.word, "\(c.typed): the word refused")
            expectScalars(found.official, c.officialWord, "\(c.typed): its official form")
            let place = try #require(T0206.places(of: c.word, in: text).first)
            #expect(found.position.line == place.line && found.position.column == place.column, "\(c.typed): at \(found.position)")
            #expect(try BuildForm.firstWordNotInFinalForm(text, marks: .compiled) == nil, "\(c.typed): refused without the marks")
        }
    }

    /// The fixture is what it says: the lexicon passes its check, the generated table has the two
    /// rows of the marks, and the made-up words are in no compiled table.
    @Test func control_theMarksAreWhatTheySay() throws {
        let marks = try Self.marks()
        expectScalars(marks.official(forVariant: Self.kmFinal) ?? "", Self.km, "the row of km")
        expectScalars(marks.official(forVariant: Self.grepFinal) ?? "", Self.grep, "the row of abgrep")
        #expect(marks.rows.count == 2, "\(marks.rows)")
        let checked = try T0189.check(suggested: [
            T0189.entry(Self.km, "km", T0189.nonFinalMark),
            T0189.entry("אב" + T0189.maqaf + Self.grep, "abgrep", T0189.nonFinalMark),
            T0189.entry(Self.count, "count"),
        ])
        #expect(checked.status == 0, "\(checked)")
        for word in [Self.km, Self.kmFinal, Self.grep, Self.grepFinal, "בלאן", "בלאנ"] {
            #expect(SpellingTable.compiled.official(forVariant: word) == nil, "\(word) is a recorded variant")
            #expect(!T0206.isKeywordWord(word), "\(word) is a keyword's word")
        }
    }
}
