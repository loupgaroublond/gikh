// Task 0212 (D-0162 item 1) replaces the tests of task 0210 that were here (m16, m17: the marks in
// the build's last-letter check, `BuildForm.firstWordNotInFinalForm(_:marks:)`). The build makes no
// last-letter check, so the function and the two tests are gone, with no counterpart: the build
// reads no mark. What stays is the other side of a mark: the formatter and the verifier honour an
// entry marked `non-final: true` (one test), and the fixture test.
//
// The file is renamed from T0210_6_BuildFormMarks; the old held and active files are removed.
// Both tests pass on the tree that still has the check (they do not call it).

import Foundation
import GikhCore
import Testing

@Suite struct T0210_6_FormatterMarks {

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

    /// `gikh fmt` (the formatter with the marks) leaves a marked entry's word as its entry spells
    /// it, alone, in a longer name (first, last, both), capitalized and in backticks; and it
    /// rewrites the same word typed with a final letter to the entry's spelling. `verify` agrees:
    /// nothing is reported for the entry's spelling, the final typing is reported on its line.
    /// This is the formatter's and the verifier's side of a mark: the build reads no mark and
    /// takes both spellings (D-0162 item 1; nothing to test through a command, since no command
    /// reads a mark from a fixture lexicon). An ordinary word typed non-final is rewritten as
    /// before.
    @Test func control_fmtAndVerifyHonourAMarkedEntrysSpelling() throws {
        let marks = try Self.marks()
        let verifier = Verifier(keywords: .compiled, spellings: marks, fallbacks: .builtIn)
        let m = T0189.maqaf
        let letWord = try T0206.letWord()
        let cases: [(spelled: String, typed: String)] = [
            (Self.km, Self.kmFinal),
            (Self.km + m + Self.km, Self.kmFinal + m + Self.kmFinal),
            (Self.count + m + Self.km, Self.count + m + Self.kmFinal),
            (Self.km + m + Self.count, Self.kmFinal + m + Self.count),
            (T0189.gershayim + Self.km, T0189.gershayim + Self.kmFinal),
            ("`" + Self.km + "`", "`" + Self.kmFinal + "`"),
            ("אב" + m + Self.grep, "אב" + m + Self.grepFinal),
            (Self.grep, Self.grepFinal),
        ]
        for c in cases {
            let spelled = try ModeBFormatter.format("\(letWord) \(c.spelled) = 1\n", spellings: marks, keywords: .compiled).text
            #expect(T0189.contains(spelled, c.spelled), "\(c.spelled): fmt changed the entry's spelling")
            #expect(verifier.verify(spelled, gikhPath: "x.gikh").isEmpty, "\(c.spelled): verify: \(verifier.verify(spelled, gikhPath: "x.gikh"))")
            let typed = T0206.replacing(c.spelled, with: c.typed, in: spelled)
            let rewritten = try ModeBFormatter.format(typed, spellings: marks, keywords: .compiled).text
            expectScalars(T0189.bare(rewritten), T0189.bare(spelled), "\(c.typed): fmt of the final typing, without markers:")
            #expect(!verifier.verify(typed, gikhPath: "x.gikh").isEmpty, "\(c.typed): verify reports nothing")
        }
        // An ordinary word typed non-final is rewritten to the final form with the marks as without.
        let ordinary = try ModeBFormatter.format("\(letWord) בלאנ = 1\n", spellings: marks, keywords: .compiled).text
        expectScalars(T0189.bare(ordinary), "\(letWord) בלאן = 1\n", "an ordinary word typed non-final")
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
