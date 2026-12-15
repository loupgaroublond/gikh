// Task 0206 (review F3 and the surviving mutants m24 and m29 of evidence/W09/0189-review.md §3),
// on ruling E1 (D-0146 item 1): `gikh fmt` deletes an invisible format character that stands
// inside a name and says so, one line per character.
//
// - F3: for a word written directly after `#` the removal line is printed once (b4c200c2 prints
//   it twice).
// - m24 ("nothing deleted in a backticked name"): between the backticks of a backticked name the
//   character is deleted and said like any other.
// - m29 ("a character at a name's end is deleted too"): a forbidden invisible character at the
//   edge of a name is not inside it; it stays the error it was and the file is left alone.
//
// Measured on b4c200c2 (evidence/W09/0206-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0206_4_InvisibleCharacterLines {

    static func c(_ value: UInt32) -> String { T0189.string([value]) }

    /// The lines of `errors` that start with `x.gikh:`.
    static func fileLines(_ errors: String) -> [String] {
        let prefix = T0189.values("x.gikh:")
        return errors.split(separator: "\n", omittingEmptySubsequences: true).map(String.init).filter {
            Array(T0189.values($0).prefix(prefix.count)) == prefix
        }
    }

    /// True if `line` names the character: `U+XXXX`, or the name of one of the five markers.
    static func names(_ line: String, _ value: UInt32) -> Bool {
        T0189.contains(line, T0206.hex(value))
            || (T0189_5_InvisibleCharacters.markerNames[value].map { T0189.contains(line, $0) } ?? false)
    }

    /// `text` with `value` put before the last scalar of the first occurrence of `word`.
    static func inserting(_ value: UInt32, intoFirst word: String, of text: String) throws -> String {
        var scalars = T0189.values(text)
        let w = T0189.values(word)
        let start = try #require(
            (0...(scalars.count - w.count)).first { Array(scalars[$0..<($0 + w.count)]) == w }, "\(word) is not in the text")
        scalars.insert(value, at: start + w.count - 1)
        return T0189.string(scalars)
    }

    // MARK: F3: once for the word after `#`

    /// `#if` with the character inside its word, a name on the next line, `#endif`.
    static func conditional(_ inside: UInt32?) throws -> String {
        let ifWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "#if"))
        let endWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "#endif"))
        let clean = "\(ifWord) DEBUG\n\(try T0206.letWord()) אבגד = 1\n\(endWord)\n"
        guard let inside else { return clean }
        return try inserting(inside, intoFirst: ifWord, of: clean)
    }

    @Test(arguments: [0x200B, 0x200D, 0x2066, 0x00AD, 0xFEFF] as [UInt32])
    func theRemovalLineForAKeywordAfterHashIsPrintedOnce(value: UInt32) throws {
        let dirty = try Self.conditional(value)
        let clean = try T0206.official(try Self.conditional(nil))
        let got = try T0206.fmt(dirty)
        #expect(got.result.status == 0, "\(T0206.hex(value)): \(got.result)")
        #expect(Array(got.text.utf8) == Array(clean.utf8), "\(T0206.hex(value)): the file is not fmt of the clean file")
        let position = try T0189.position(of: value, in: dirty)
        let lines = T0189.lines(got.result.standardError, at: "x.gikh", line: position.line, column: position.column)
        #expect(lines.count == 1, "\(T0206.hex(value)): \(lines.count) lines at \(position.line):\(position.column): \(got.result)")
        #expect(lines.allSatisfy { Self.names($0, value) }, "\(T0206.hex(value)): \(got.result)")
        #expect(Self.fileLines(got.result.standardError).count == 1, "\(T0206.hex(value)): \(got.result)")
    }

    /// The same for a word after `#` that is no keyword, and with a second character in an
    /// ordinary name of the same file: one line each, two in all.
    @Test(arguments: [0x200B, 0x2066] as [UInt32])
    func theRemovalLineForAnyWordAfterHashIsPrintedOnce(value: UInt32) throws {
        let letWord = try T0206.letWord()
        func file(_ a: String, _ b: String) -> String { "\(letWord) הוזח = #אב\(a)גד(1)\n\(letWord) חט\(b)יכל = 2\n" }
        let dirty = file(Self.c(value), Self.c(0x200D))
        let clean = try T0206.official(file("", ""))
        let got = try T0206.fmt(dirty)
        #expect(got.result.status == 0, "\(got.result)")
        #expect(Array(got.text.utf8) == Array(clean.utf8), "the file is not fmt of the clean file")
        for removed in [value, 0x200D] {
            let position = try T0189.position(of: removed, in: dirty)
            let lines = T0189.lines(got.result.standardError, at: "x.gikh", line: position.line, column: position.column)
            #expect(lines.count == 1, "\(T0206.hex(removed)): \(lines.count) lines at \(position.line):\(position.column): \(got.result)")
            #expect(lines.allSatisfy { Self.names($0, removed) }, "\(got.result)")
        }
        #expect(Self.fileLines(got.result.standardError).count == 2, "\(got.result)")
    }

    // MARK: Controls (pass on b4c200c2)

    /// One line per character for names that do not follow `#`: two characters in one name and
    /// the same character at the same column of two lines give three lines, not fewer.
    @Test func control_oneLineForEachCharacterOfOrdinaryNames() throws {
        let letWord = try T0206.letWord()
        func file(_ a: String, _ b: String) -> String {
            "\(letWord) אב\(a)גד\(b)הו = 1\n\(letWord) זח\(a)טי = 2\n"
        }
        let dirty = file(Self.c(0x200B), Self.c(0x200D))
        let clean = try T0206.official(file("", ""))
        let got = try T0206.fmt(dirty)
        #expect(got.result.status == 0, "\(got.result)")
        #expect(Array(got.text.utf8) == Array(clean.utf8))
        #expect(Self.fileLines(got.result.standardError).count == 3, "\(got.result)")
        for place in T0206.places(of: Self.c(0x200B), in: dirty) + T0206.places(of: Self.c(0x200D), in: dirty) {
            #expect(
                T0189.lines(got.result.standardError, at: "x.gikh", line: place.line, column: place.column).count == 1,
                "\(place): \(got.result)")
        }
    }

    /// m24: between the backticks of a backticked name the character is deleted and said, in the
    /// middle of the name and beside a backtick; a backticked keyword's word stays a name.
    @Test(arguments: [0x200B, 0x200D, 0x2066, 0x200F, 0x00AD, 0xFEFF] as [UInt32])
    func control_fmtDeletesAnInvisibleCharacterInABacktickedName(value: UInt32) throws {
        let letWord = try T0206.letWord()
        let inWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "in"))
        let keyword = T0189.values(inWord)
        let split = T0189.string(Array(keyword.prefix(1))) + Self.c(value) + T0189.string(Array(keyword.dropFirst()))
        let names: [(dirty: String, clean: String)] = [
            ("`אב\(Self.c(value))גד`", "`אבגד`"),
            ("`אבגד\(Self.c(value))`", "`אבגד`"),
            ("`\(split)`", "`\(inWord)`"),
        ]
        for name in names {
            let dirty = "\(letWord) \(name.dirty) = 1\n"
            let clean = try T0206.official("\(letWord) \(name.clean) = 1\n")
            try #require(T0189.contains(clean, name.clean), "fmt does not keep the backticked name")
            let got = try T0206.fmt(dirty)
            #expect(got.result.status == 0, "\(T0206.hex(value)): \(got.result)")
            #expect(
                Array(got.text.utf8) == Array(clean.utf8),
                "\(T0206.hex(value)): the file after fmt is not fmt of the name without the character: \(T0189.values(got.text).map(T0206.hex))")
            let position = try T0189.position(of: value, in: dirty)
            let lines = T0189.lines(got.result.standardError, at: "x.gikh", line: position.line, column: position.column)
            #expect(lines.count == 1 && lines.allSatisfy { Self.names($0, value) }, "\(T0206.hex(value)): \(got.result)")
        }
    }

    /// m29: a forbidden invisible character after the last letter of a name, or before its first,
    /// is not inside the name: `fmt` fails, names the place and leaves the file byte for byte.
    /// (A character between a letter and a maqaf of the same name is inside it and is not tried.)
    @Test(arguments: [0x200B, 0x200C, 0x200D, 0x2060, 0x00AD, 0x061C, 0xFEFF, 0x200E, 0x202A] as [UInt32])
    func control_anInvisibleCharacterAtTheEdgeOfANameIsStillAnError(value: UInt32) throws {
        let letWord = try T0206.letWord()
        let printWord = try T0206.printWord()
        for dirty in [
            "\(letWord) אבגד\(Self.c(value)) = 1\n",
            "\(letWord) \(Self.c(value))אבגד = 1\n",
            "\(letWord) אבגד = 1\n\(printWord)(אבגד\(Self.c(value)))\n",
        ] {
            let got = try T0206.fmt(dirty)
            #expect(got.result.status == 1, "\(T0206.hex(value)): \(got.result)")
            #expect(Array(got.text.utf8) == Array(dirty.utf8), "\(T0206.hex(value)): the file was changed: \(T0189.values(got.text).map(T0206.hex))")
            let position = try T0189.position(of: value, in: dirty)
            #expect(
                !T0189.lines(got.result.standardError, at: "x.gikh", line: position.line, column: position.column).isEmpty,
                "\(T0206.hex(value)): no line at \(position.line):\(position.column): \(got.result)")
        }
    }

    /// One of the five markers at the edge of a name is a marker between tokens: `fmt` places the
    /// markers anew, as it always did, and has removed nothing from inside a name, so it says nothing.
    @Test(arguments: T0189_5_InvisibleCharacters.markers)
    func control_aMarkerAtTheEdgeOfANameIsReplacedAndNothingIsSaid(value: UInt32) throws {
        let letWord = try T0206.letWord()
        let clean = try T0206.official("\(letWord) אבגד = 1\n")
        for dirty in ["\(letWord) אבגד\(Self.c(value)) = 1\n", "\(letWord) \(Self.c(value))אבגד = 1\n"] {
            let got = try T0206.fmt(dirty)
            #expect(got.result.status == 0, "\(T0206.hex(value)): \(got.result)")
            #expect(Array(got.text.utf8) == Array(clean.utf8), "\(T0206.hex(value)): \(T0189.values(got.text).map(T0206.hex))")
            #expect(Self.fileLines(got.result.standardError).isEmpty, "\(T0206.hex(value)): \(got.result)")
        }
    }

    @Test func control_theNamesAreFree() throws {
        for word in ["אבגד", "הוזח", "חטיכל", "אבגדהו", "זחטי", "הוז"] { try T0189.requireFree(word) }
    }
}
