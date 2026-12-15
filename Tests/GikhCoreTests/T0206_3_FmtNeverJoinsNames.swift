// Task 0206, D-0158 item 2 (review F2): `gikh fmt` never joins two different names. When putting
// a file in official form would make two names that differ today the same (final forms, removed
// invisible characters, ligatures), `fmt` reports both places and leaves the file unchanged.
//
// On b4c200c2 a file with the names `בלאנ` and `בלאן` is rewritten to hold one name twice, with
// exit 0 and (for a final form or a ligature) not a word said.
//
// Measured on b4c200c2 (evidence/W09/0206-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0206_3_FmtNeverJoinsNames {

    /// Two names that are different today and that the official form writes alike: `official` is
    /// how both come out.
    struct Pair: Sendable, CustomTestStringConvertible {
        var kind: String
        var first: String
        var second: String
        var official: String
        var testDescription: String { kind }
    }

    static func c(_ value: UInt32) -> String { T0189.string([value]) }

    static func nonFinal(_ word: String) -> String {
        let v = T0189.values(word)
        return T0189.string(Array(v.dropLast()) + [T0189.nonFinalOfFinal[v[v.count - 1]]!])
    }

    /// The pairs that need nothing from the compiled tables.
    static let fixedPairs: [Pair] =
        T0189_1_FinalForms.madeUp.map { Pair(kind: "final form of \($0)", first: nonFinal($0), second: $0, official: $0) }
        + [
            Pair(
                kind: "final form before a maqaf", first: "בלאנ" + T0189.maqaf + "הוז", second: "בלאן" + T0189.maqaf + "הוז",
                official: "בלאן" + T0189.maqaf + "הוז"),
            Pair(
                kind: "final form, the official name first", first: "גלאץ", second: "גלאצ", official: "גלאץ"),
            Pair(kind: "U+200B inside a name", first: "אב" + c(0x200B) + "גד", second: "אבגד", official: "אבגד"),
            Pair(kind: "U+00AD inside a name", first: "אבגד", second: "אב" + c(0x00AD) + "גד", official: "אבגד"),
            Pair(kind: "LRI inside a name", first: "אב" + c(0x2066) + "גד", second: "אבגד", official: "אבגד"),
            // Neither name is in official form; both come out as the same third spelling.
            Pair(
                kind: "two invisible characters", first: "אב" + c(0x200B) + "גד", second: "אבג" + c(0x200D) + "ד", official: "אבגד"),
            Pair(
                kind: "an invisible character and a final form", first: "אב" + c(0x200B) + "גנ", second: "אבגן", official: "אבגן"),
            Pair(kind: "in backticks", first: "`אב" + c(0x200B) + "גד`", second: "`אבגד`", official: "`אבגד`"),
            // A presentation form (U+FB1F, the ligature of two yuds with a pasekh) and its stored form.
            Pair(
                kind: "a presentation-form ligature", first: "גד" + c(0xFB1F) + "ל", second: "גד" + c(0x05F2) + c(0x05B7) + "ל",
                official: "גד" + c(0x05F2) + c(0x05B7) + "ל"),
        ]

    /// A recorded variant that types a ligature as two letters, beside its official spelling.
    static func ligaturePair() throws -> Pair {
        let row = try T0206.digraphRow()
        return Pair(kind: "two letters and their ligature", first: row.variant, second: row.official, official: row.official)
    }

    static func allPairs() throws -> [Pair] { fixedPairs + [try ligaturePair()] }

    /// Two declarations and a use of both; nothing here is in `fmt` form yet.
    static func file(_ first: String, _ second: String) throws -> String {
        "\(try T0206.letWord()) \(first) = 1\n\(try T0206.letWord()) \(second) = 2\n\(try T0206.printWord())(\(first), \(second))\n"
    }

    // MARK: fmt refuses to join

    @Test(arguments: fixedPairs.indices)
    func fmtLeavesAFileInWhichItWouldJoinTwoNames(index: Int) throws {
        try Self.expectRefused(Self.fixedPairs[index])
    }

    @Test func fmtLeavesAFileInWhichALigatureWouldJoinTwoNames() throws {
        try Self.expectRefused(try Self.ligaturePair())
    }

    static func expectRefused(_ pair: Pair, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
        try #require(!T0189.same(pair.first, pair.second))
        let text = try file(pair.first, pair.second)
        let got = try T0206.fmt(text)
        #expect(got.result.status != 0, "\(pair.kind): \(got.result)", sourceLocation: sourceLocation)
        #expect(
            Array(got.text.utf8) == Array(text.utf8), "\(pair.kind): the file was changed: \(T0189.values(got.text).map(T0206.hex))",
            sourceLocation: sourceLocation)
        // Both places: a place of each of the two names, by file, line and column.
        let output = got.result.standardError + got.result.standardOutput
        for name in [pair.first, pair.second] {
            #expect(
                saysWhere(output, name: name, other: T0189.same(name, pair.first) ? pair.second : pair.first, in: text),
                "\(pair.kind): no place of \(T0189.values(name).map(T0206.hex)) is named: \(got.result)",
                sourceLocation: sourceLocation)
        }
    }

    /// True if `output` names a place inside an occurrence of `name` (one that is not also the
    /// start of an occurrence of `other`).
    static func saysWhere(_ output: String, name: String, other: String, in text: String) -> Bool {
        let length = name.unicodeScalars.count
        let others = Set(T0206.places(of: other, in: text))
        return T0206.places(of: name, in: text).filter { !others.contains($0) }.contains {
            T0206.mentions(output, file: "x.gikh", line: $0.line, columns: $0.column...($0.column + length - 1))
        }
    }

    /// With a second file in the same call, the file that would lose a name is left and the call
    /// fails; in a directory the same.
    @Test func fmtOfSeveralFilesLeavesTheOneItWouldJoin() throws {
        let work = try T0206.work("several")
        defer { try? FileManager.default.removeItem(at: work) }
        let pair = Self.fixedPairs[2]
        let text = try Self.file(pair.first, pair.second)
        try T0189.write(text, work.appending(path: "d/x.gikh"))
        try T0189.write(try Self.file("הוז", "חטי"), work.appending(path: "d/y.gikh"))
        let got = try W08R.gikh(["fmt", "d"], in: work)
        #expect(got.status != 0, "\(got)")
        #expect(try T0189.bytes(work.appending(path: "d/x.gikh")) == Array(text.utf8), "x.gikh was changed")
        #expect(T0206.mentionsAPlace(of: pair.first, in: text, file: "d/x.gikh", output: got.standardError + got.standardOutput), "\(got)")
    }

    // MARK: Controls (pass on b4c200c2)

    /// One name typed the same way wherever it stands is no join: the file is formatted as before,
    /// byte for byte like the file typed in official form.
    @Test func control_aFileInWhichNothingIsJoinedIsFormattedAsBefore() throws {
        for pair in try Self.allPairs() {
            let expected = try T0206.official(try Self.file(pair.official, "הוז"))
            for typed in [pair.first, pair.second] {
                let got = try T0206.fmt(try Self.file(typed, "הוז"))
                #expect(got.result.status == 0, "\(pair.kind): \(got.result)")
                #expect(
                    Array(got.text.utf8) == Array(expected.utf8),
                    "\(pair.kind): fmt of the file with one name is not fmt of the official file: \(T0189.values(got.text).map(T0206.hex))")
            }
        }
    }

    /// Two names that are both rewritten and stay different are no join either.
    @Test func control_twoNamesThatStayDifferentAreFormatted() throws {
        let cases: [(first: String, second: String, officialFirst: String, officialSecond: String)] = [
            ("בלאנ", "גלאצ", "בלאן", "גלאץ"),
            ("אב" + Self.c(0x200B) + "גד", "אבגה", "אבגד", "אבגה"),
            ("בלאנ", "בלאן" + T0189.maqaf + "הוז", "בלאן", "בלאן" + T0189.maqaf + "הוז"),
            // A name of one letter keeps its letter, so it never meets the final letter.
            ("נ", "ן", "נ", "ן"),
        ]
        for c in cases {
            let expected = try T0206.official(try Self.file(c.officialFirst, c.officialSecond))
            let got = try T0206.fmt(try Self.file(c.first, c.second))
            #expect(got.result.status == 0, "\(got.result)")
            #expect(Array(got.text.utf8) == Array(expected.utf8), "\(T0189.values(got.text).map(T0206.hex))")
        }
    }

    /// The pairs are what they say: two different names, each of which alone comes out as
    /// `official`; and the made-up words are in no table.
    @Test func control_thePairsAreDifferentNamesThatComeOutAlike() throws {
        for pair in try Self.allPairs() {
            #expect(!T0189.same(pair.first, pair.second), "\(pair.kind)")
            // Each name alone comes out as `official`.
            for typed in [pair.first, pair.second] {
                let got = try T0206.fmt("\(try T0206.letWord()) \(typed) = 1\n")
                #expect(got.result.status == 0, "\(pair.kind): \(got.result)")
                expectScalars(T0189.bare(got.text), "\(try T0206.letWord()) \(pair.official) = 1\n", "\(pair.kind): the name alone, after fmt:")
            }
        }
        for word in ["אבגד", "אבגה", "אבגן", "הוז", "חטי"] { try T0189.requireFree(word) }
    }
}
