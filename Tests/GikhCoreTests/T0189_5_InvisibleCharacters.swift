// Task 0189, rulings E1 and A8 (D-0146 item 1, D-0144 item 5; "let's just lint those out, no need
// to be strict"): `gikh fmt` deletes an invisible format character that stands inside a name, says
// what it removed and where, and goes on; `gikh verify` reports such a character; the build, which
// accepts only the official form, still refuses the file.
//
// This reverses D-0035 item 4 and docs/fmt-and-verify.md §4.1 (`fmt` rejects a marker inside a
// token and names its position).
//
// The characters: the five markers `fmt` itself places (RLM, LRI, RLI, FSI, PDI); the three ranges
// of the design document ("Why the stored form matters": U+200B–U+200D, U+202A–U+202E,
// U+2060–U+206F); and U+061C, U+00AD, U+FEFF of question A8, with U+200E beside them.
//
// Measured on `9d82ac23` (evidence/W09/0189-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0189_5_InvisibleCharacters {

    static let markers: [UInt32] = [0x200F, 0x2066, 0x2067, 0x2068, 0x2069]
    static let designRanges: [UInt32] =
        Array(0x200B...0x200D) + Array(0x202A...0x202E) + Array(0x2060...0x2065) + Array(0x206A...0x206F)
    static let others: [UInt32] = [0x061C, 0x00AD, 0xFEFF, 0x200E]
    static let all: [UInt32] = markers + designRanges + others

    static let markerNames: [UInt32: String] = [0x200F: "RLM", 0x2066: "LRI", 0x2067: "RLI", 0x2068: "FSI", 0x2069: "PDI"]

    static func hex(_ value: UInt32) -> String {
        let digits = String(value, radix: 16, uppercase: true)
        return "U+" + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    static func c(_ value: UInt32) -> String { T0189.string([value]) }

    static func letWord() throws -> String { try #require(KeywordTable.compiled.yiddish(forEnglish: "let")) }

    /// `let אב⟨X⟩גד = 1`: a made-up name with the character between its letters.
    static func oneName(_ inside: String) throws -> String { "\(try letWord()) אב\(inside)גד = 1\n" }

    /// True if a line of `errors` that starts with `<path>:<line>:<column>:` names the character:
    /// its code point as `U+XXXX`, or for one of the five markers its name (the way every message
    /// about a marker names it today).
    static func says(_ errors: String, removed value: UInt32, at path: String, _ position: (line: Int, column: Int)) -> Bool {
        T0189.lines(errors, at: path, line: position.line, column: position.column).contains { line in
            T0189.contains(line, hex(value)) || (markerNames[value].map { T0189.contains(line, $0) } ?? false)
        }
    }

    /// `gikh fmt` of `text` as `<name>` in a new directory: the result and the file afterwards.
    static func fmt(_ text: String, name: String = "x.gikh") throws -> (result: W08R.ProcessResult, text: String) {
        let work = try T0189.work("fmt")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(text, work.appending(path: name))
        let result = try W08R.gikh(["fmt", name], in: work)
        return (result, try T0189.text(work.appending(path: name)))
    }

    // MARK: fmt removes it and says so

    @Test(arguments: all)
    func fmtDeletesAnInvisibleCharacterInsideAName(value: UInt32) throws {
        let dirty = try Self.oneName(Self.c(value))
        let clean = try Self.fmt(try Self.oneName(""))
        try #require(clean.result.status == 0, "fmt of the clean file: \(clean.result)")
        try #require(!T0189.values(T0189.bare(clean.text)).contains(value))

        let got = try Self.fmt(dirty)
        #expect(got.result.status == 0, "\(Self.hex(value)): \(got.result)")
        #expect(
            Array(got.text.utf8) == Array(clean.text.utf8),
            "\(Self.hex(value)): the file after fmt is not fmt of the name without the character: \(T0189.values(got.text).map(Self.hex))")
        let position = try T0189.position(of: value, in: dirty)
        #expect(
            Self.says(got.result.standardError, removed: value, at: "x.gikh", position),
            "\(Self.hex(value)): no line says what was removed at \(position.line):\(position.column): \(got.result)")
    }

    /// Five names with a character inside (one name with two), a string and a comment that hold
    /// such characters as text. `inName` false gives the same file without the characters in names.
    static func severalNames(inName: Bool) throws -> String {
        let letWord = try letWord()
        let printWord = try #require(try T0189.realLexicon().entries(english: "print").first?.yiddish)
        func n(_ value: UInt32) -> String { inName ? c(value) : "" }
        return "\(letWord) אב\(n(0x200D))גד = 1\n"
            + "\(letWord) הו\(n(0x2066))זח\(n(0x200C))טי = אבגד\n"
            + "\(letWord) כלמ = \"a\(c(0x200D))b\(c(0x2067))\" // x\(c(0x200F))y\(c(0x200B))\n"
            + "\(printWord)(אב\(n(0x2060))גד, הוזח\(n(0x00AD))טי, אב\(n(0x202E))גד)\n"
    }

    @Test func fmtDeletesEveryOneSaysEachAndGoesOn() throws {
        let work = try T0189.work("several")
        defer { try? FileManager.default.removeItem(at: work) }
        let dirty = try Self.severalNames(inName: true)
        let clean = try Self.severalNames(inName: false)
        let other = "\(try Self.letWord()) נסע = 2\n"
        try T0189.write(dirty, work.appending(path: "x.gikh"))
        try T0189.write(clean, work.appending(path: "clean/x.gikh"))
        try T0189.write(other, work.appending(path: "y.gikh"))
        try T0189.write(other, work.appending(path: "clean/y.gikh"))
        let expected = try W08R.gikh(["fmt", "clean"], in: work)
        try #require(expected.status == 0, "fmt of the clean files: \(expected)")

        let got = try W08R.gikh(["fmt", "x.gikh", "y.gikh"], in: work)
        #expect(got.status == 0, "\(got)")
        // The file is fmt of the same file without those characters; the string and the comment
        // keep theirs (they are in the clean file too); the file after it is formatted as well.
        #expect(try T0189.bytes(work.appending(path: "x.gikh")) == (try T0189.bytes(work.appending(path: "clean/x.gikh"))), "x.gikh")
        #expect(try T0189.bytes(work.appending(path: "y.gikh")) == (try T0189.bytes(work.appending(path: "clean/y.gikh"))), "y.gikh")
        let kept = T0189.values(try T0189.text(work.appending(path: "x.gikh")))
        #expect(kept.filter { $0 == 0x200D }.count == 1 && kept.contains(0x200B), "the string or the comment lost a character")
        // Each removal is said, at its place in the file as it was given.
        for value: UInt32 in [0x200D, 0x2066, 0x200C, 0x2060, 0x00AD, 0x202E] {
            let position = try T0189.position(of: value, in: dirty)
            #expect(
                Self.says(got.standardError, removed: value, at: "x.gikh", position),
                "\(Self.hex(value)): no line says what was removed at \(position.line):\(position.column): \(got)")
        }
        // What fmt wrote is in official form and builds.
        let verified = try W08R.gikh(["verify", "x.gikh", "y.gikh"], in: work)
        #expect(verified.status == 0, "verify after fmt: \(verified)")
        if let printed = try T0189.gikhPrints("x.gikh", in: work, "after fmt") {
            expectScalars(printed, "1 1 1\n", "the program prints")
        }
    }

    @Test(arguments: [0x200D, 0x2066, 0x200F, 0x202A, 0x2060, 0xFEFF] as [UInt32])
    func theFormatterItselfDeletesIt(value: UInt32) throws {
        // What `gikh fmt -` and `gikh to-yiddish` on a Mode B file run.
        let clean = try ModeBFormatter.format(try Self.oneName(""), spellings: .compiled, keywords: .compiled)
        let got = try ModeBFormatter.format(try Self.oneName(Self.c(value)), spellings: .compiled, keywords: .compiled)
        #expect(Array(got.text.utf8) == Array(clean.text.utf8), "\(Self.hex(value)): \(T0189.values(got.text).map(Self.hex))")
    }

    // MARK: Controls (pass on 9d82ac23)

    /// `verify` reports the character at its place and fails.
    @Test(arguments: all)
    func control_verifyReportsAnInvisibleCharacterInsideAName(value: UInt32) throws {
        let work = try T0189.work("verify")
        defer { try? FileManager.default.removeItem(at: work) }
        let clean = try Self.fmt(try Self.oneName(""))
        try #require(clean.result.status == 0, "\(clean.result)")
        // The file in fmt form, with the character put into the name.
        var scalars = T0189.values(clean.text)
        let gimel = try #require(scalars.firstIndex(of: 0x05D2))
        scalars.insert(value, at: gimel)
        let dirty = T0189.string(scalars)
        try T0189.write(dirty, work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["verify", "x.gikh"], in: work)
        #expect(result.status == 1, "\(Self.hex(value)): \(result)")
        let position = (line: 1, column: gimel + 1)
        #expect(
            !T0189.lines(result.standardOutput, at: "x.gikh", line: position.line, column: position.column).isEmpty,
            "\(Self.hex(value)): no problem at \(position.line):\(position.column): \(result)")
    }

    /// The build takes only the official form: a file with such a character is refused and nothing
    /// is built.
    @Test(arguments: [0x200D, 0x2066, 0x200F, 0x00AD] as [UInt32])
    func control_theBuildStillRefusesTheFile(value: UInt32) throws {
        let work = try T0189.work("build")
        defer { try? FileManager.default.removeItem(at: work) }
        let clean = try Self.fmt(try Self.oneName(""))
        try #require(clean.result.status == 0, "\(clean.result)")
        var scalars = T0189.values(clean.text)
        scalars.insert(value, at: try #require(scalars.firstIndex(of: 0x05D2)))
        try T0189.write(T0189.string(scalars), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["compile", "x.gikh", "-o", "program"], in: work)
        #expect(result.status == 1, "\(Self.hex(value)): \(result)")
        #expect(!FileManager.default.fileExists(atPath: work.appending(path: "program").path))
        // The same file without the character builds.
        try T0189.write(clean.text, work.appending(path: "clean.gikh"))
        let built = try W08R.gikh(["compile", "clean.gikh", "-o", "clean-program"], in: work)
        #expect(built.status == 0, "the clean file: \(built)")
    }

    /// Inside string text and comments such a character is text, and `fmt` keeps it (B10).
    @Test func control_fmtKeepsInvisibleCharactersInStringsAndComments() throws {
        let text = "\(try Self.letWord()) כלמ = \"a\(Self.c(0x200D))b\(Self.c(0x2067))\" // x\(Self.c(0x200F))y\(Self.c(0x200B))\n"
        let got = try Self.fmt(text)
        #expect(got.result.status == 0, "\(got.result)")
        let kept = T0189.values(got.text)
        #expect(kept.contains(0x200D) && kept.contains(0x200B))
        // Formatting again changes nothing: the kept characters are stable.
        let again = try Self.fmt(got.text)
        #expect(Array(again.text.utf8) == Array(got.text.utf8))
        // Without the markers fmt adds, the text between the quotes and after `//` is as typed.
        #expect(T0189.contains(got.text, "\"a\(Self.c(0x200D))b\(Self.c(0x2067))\""))
        #expect(T0189.contains(got.text, "// x\(Self.c(0x200F))y\(Self.c(0x200B))"))
    }

    /// The made-up names are in no table, and the lists hold each character once.
    @Test func control_theNamesAreFreeAndTheListIsWhatTheHeaderSays() throws {
        for word in ["אבגד", "הוזחטי", "כלמ", "נסע"] { try T0189.requireFree(word) }
        #expect(Set(Self.all).count == Self.all.count)
        #expect(Self.all.count == 5 + (3 + 5 + 16 - 4) + 4)
    }
}
