// Task 0189 (D-0144 items 1, 2, 6, 8; D-0146 item 1): what the held suites T0189_* share.
//
// Almost everything here goes through the `gikh` of this build (`W08R.gikh`), each test in a new
// temporary directory: `lexicon --check`, `fmt`, `verify`, `to-yiddish`, `to-english`, `to-hybrid`,
// `compile`. Library calls are used only where no command can show the behaviour (a formatter with
// a spelling table generated from a fixture lexicon; `NameConverter` on a fixture lexicon;
// `SlashFlip`), and only with declarations that exist at `9d82ac23`.
//
// Yiddish in these files: words made up for a fixture are written with plain Hebrew letters (no
// point, no ligature), so nothing invisible can differ; every point, maqaf, gershayim and
// invisible character is written as `\u{…}`. Words of the real lexicon are read from it when a
// test runs, never typed here, except the one word the user ruled (`fallthrough`).
// Texts are compared by Unicode scalars or bytes, never with `String ==`.

import Foundation
import GikhCore
import Testing

enum T0189 {

    // MARK: Places

    /// The repository root, located from this file (`Tests/GikhCoreTests/` once activated).
    static let repository: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../..")
        .standardizedFileURL

    /// `lexicon/` of the repository.
    static let realLexiconDirectory: URL = repository.appending(path: "lexicon")

    static func realLexicon() throws -> Lexicon { try Lexicon.load(directory: realLexiconDirectory) }

    static func work(_ label: String) throws -> URL { try W08R.temporaryDirectory("t0189-\(label)") }

    static func write(_ text: String, _ url: URL) throws { try W08R.write(text, to: url) }

    static func bytes(_ url: URL) throws -> [UInt8] { Array(try Data(contentsOf: url)) }

    static func text(_ url: URL) throws -> String { String(decoding: try Data(contentsOf: url), as: UTF8.self) }

    // MARK: Characters

    static let maqaf = "\u{05BE}"
    static let gershayim = "\u{05F4}"

    /// Final letter → its non-final form.
    static let nonFinalOfFinal: [UInt32: UInt32] = [
        0x05DA: 0x05DB, 0x05DD: 0x05DE, 0x05DF: 0x05E0, 0x05E3: 0x05E4, 0x05E5: 0x05E6,
    ]

    static func string(_ values: [UInt32]) -> String {
        var view = String.UnicodeScalarView()
        for value in values { view.append(Unicode.Scalar(value)!) }
        return String(view)
    }

    static func values(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }

    static func same(_ a: String, _ b: String) -> Bool { values(a) == values(b) }

    /// True if the scalars of `part` occur in `text` in a row (never `String.contains`, which
    /// compares by canonical equivalence and by characters).
    static func contains(_ text: String, _ part: String) -> Bool {
        let t = values(text)
        let p = values(part)
        guard !p.isEmpty, t.count >= p.count else { return false }
        for start in 0...(t.count - p.count) where Array(t[start..<(start + p.count)]) == p { return true }
        return false
    }

    /// `word`, which must end in a final letter, with that letter in its non-final form.
    static func withNonFinalLastLetter(_ word: String) throws -> String {
        var v = values(word)
        let last = try #require(v.last)
        v[v.count - 1] = try #require(nonFinalOfFinal[last], "\(word) does not end in a final letter")
        return string(v)
    }

    /// The text without the five bidi markers `gikh fmt` places (RLM, LRI, RLI, FSI, PDI).
    static func bare(_ text: String) -> String {
        string(values(text).filter { $0 != 0x200F && !(0x2066...0x2069).contains($0) })
    }

    /// Line and column (1-based, in scalars, as every `gikh` message counts them) of the first
    /// scalar `value` in `text`.
    static func position(of value: UInt32, in text: String) throws -> (line: Int, column: Int) {
        var line = 1
        var column = 1
        for scalar in text.unicodeScalars {
            if scalar.value == value { return (line, column) }
            if scalar == "\n" {
                line += 1
                column = 1
            } else {
                column += 1
            }
        }
        throw W08RFailure("no U+\(String(value, radix: 16, uppercase: true)) in the text")
    }

    // MARK: Fixture lexicons

    /// How an entry says that its last letter is non-final on purpose (D-0144 item 1: "an entry
    /// that ends in a non-final letter on purpose says so in the entry"). No ruling and no document
    /// names the key; this is the one place that does (evidence/W09/0189-tests-report.md, choice 1).
    static let nonFinalMark = "non-final: true"

    /// One entry, written on one line as a YAML flow mapping. `more` is further `key: value` text.
    static func entry(_ yiddish: String, _ english: String, _ more: String = "") -> String {
        "{yiddish: \(yiddish), english: \(english), note: \"A fixture word.\"" + (more.isEmpty ? "" : ", " + more) + "}"
    }

    /// Tier-file text: the header on lines 1 to 3, one entry per line from line 4.
    static func tierText(_ tier: String, _ entries: [String]) -> String {
        let header = "format: 1\ntier: \(tier)\n"
        if entries.isEmpty { return header + "entries: []\n" }
        return header + "entries:\n" + entries.map { "  - \($0)\n" }.joined()
    }

    /// Writes `<work>/<name>/{canonical,suggested,candidates}.yaml` and returns the directory.
    @discardableResult
    static func writeLexicon(
        in work: URL, name: String = "lex", canonical: [String] = [], suggested: [String]
    ) throws -> URL {
        let directory = work.appending(path: name)
        try write(tierText("canonical", canonical), directory.appending(path: "canonical.yaml"))
        try write(tierText("suggested", suggested), directory.appending(path: "suggested.yaml"))
        try write(tierText("candidates", []), directory.appending(path: "candidates.yaml"))
        return directory
    }

    /// The same lexicon, loaded in memory; the tier files are labelled by their bare names.
    static func loadLexicon(canonical: [String] = [], suggested: [String]) throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: tierText("canonical", canonical), file: "canonical.yaml"),
            suggested: SourceText(text: tierText("suggested", suggested), file: "suggested.yaml"))
    }

    /// `gikh lexicon --check` on a lexicon written into a new directory.
    static func check(canonical: [String] = [], suggested: [String]) throws -> W08R.ProcessResult {
        let work = try work("check")
        defer { try? FileManager.default.removeItem(at: work) }
        try writeLexicon(in: work, canonical: canonical, suggested: suggested)
        return try W08R.gikh(["lexicon", "--check", "lex"], in: work)
    }

    /// True if a line of `output` holds `<file>:<line>` followed by something that is not a digit.
    static func names(_ output: String, file: String, line: Int) -> Bool {
        let wanted = values("\(file):\(line)")
        let all = values(output)
        guard all.count >= wanted.count else { return false }
        for start in 0...(all.count - wanted.count) where Array(all[start..<(start + wanted.count)]) == wanted {
            let after = start + wanted.count
            if after == all.count || !(0x30...0x39).contains(all[after]) { return true }
        }
        return false
    }

    /// The lines of `output` that start with `<path>:<line>:<column>:`.
    static func lines(_ output: String, at path: String, line: Int, column: Int) -> [String] {
        let prefix = values("\(path):\(line):\(column):")
        return output.split(separator: "\n", omittingEmptySubsequences: true).map(String.init).filter {
            Array(values($0).prefix(prefix.count)) == prefix
        }
    }

    // MARK: Words that must be free

    /// Fails unless `word` is neither a keyword's word, nor a recorded variant, nor a word of the
    /// real lexicon: a made-up word that the compiled tables leave alone.
    static func requireFree(_ word: String, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws {
        try #require(KeywordTable.compiled.english(forYiddish: word) == nil, "\(word) is a keyword", sourceLocation: sourceLocation)
        try #require(
            SpellingTable.compiled.official(forVariant: word) == nil, "\(word) is a recorded variant",
            sourceLocation: sourceLocation)
        try #require(!(try realLexicon().containsWord(word)), "\(word) is in the lexicon", sourceLocation: sourceLocation)
    }

    // MARK: Programs

    /// Builds the English program `source` with swiftc and returns what it prints.
    static func englishPrints(_ source: String, in work: URL) throws -> String {
        let directory = work.appending(path: "english")
        try write(source, directory.appending(path: "main.swift"))
        let built = try W08R.xcrun(["swiftc", "-swift-version", "6", "main.swift", "-o", "english-program"], in: directory)
        guard built.status == 0 else { throw W08RFailure("swiftc on the English program: \(built)") }
        let ran = try W08R.run(directory.appending(path: "english-program"), [], in: directory)
        guard ran.status == 0 else { throw W08RFailure("the English program: \(ran)") }
        return ran.standardOutput
    }

    /// `gikh compile <gikh path> -o <name>` in `work`, then runs the result; nil with an issue
    /// when either step says no.
    static func gikhPrints(
        _ path: String, name: String = "gikh-program", in work: URL, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> String? {
        let built = try W08R.gikh(["compile", path, "-o", name], in: work)
        guard built.status == 0 else {
            Issue.record("\(context): gikh compile: \(built)", sourceLocation: sourceLocation)
            return nil
        }
        let ran = try W08R.run(work.appending(path: name), [], in: work)
        guard ran.status == 0 else {
            Issue.record("\(context): the compiled program: \(ran)", sourceLocation: sourceLocation)
            return nil
        }
        return ran.standardOutput
    }

    /// One English program, named, with what it prints.
    struct Program: Sendable, CustomTestStringConvertible {
        var name: String
        var source: String
        var prints: String
        var testDescription: String { name }
    }

    /// Everything a round trip promises for `program` (the design's "Round trips"; D-0144 item 6):
    /// A→B says yes; A→B→A gives the English file back byte for byte; B→C→B gives the Mode B file
    /// back byte for byte; `verify` finds nothing in the Mode B file; the English program and the
    /// program compiled from Mode B both print `program.prints`. Returns the Mode B text, or nil
    /// when A→B said no.
    @discardableResult
    static func expectRoundTrips(
        _ program: Program, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> String? {
        let work = try work("program")
        defer { try? FileManager.default.removeItem(at: work) }
        try write(program.source, work.appending(path: "a/main.swift"))

        let toB = try W08R.gikh(["to-yiddish", "a", "-o", "b"], in: work)
        guard toB.status == 0 else {
            Issue.record("\(program.name): to-yiddish: \(toB)", sourceLocation: sourceLocation)
            return nil
        }
        let modeB = work.appending(path: "b/main.gikh")

        let toA = try W08R.gikh(["to-english", "b", "-o", "back-a"], in: work)
        #expect(toA.status == 0, "\(program.name): to-english: \(toA)", sourceLocation: sourceLocation)
        let backA = (try? bytes(work.appending(path: "back-a/main.swift"))) ?? []
        #expect(
            backA == Array(program.source.utf8),
            "\(program.name): A→B→A is not byte-exact: \(String(decoding: backA, as: UTF8.self).debugDescription)",
            sourceLocation: sourceLocation)

        let toC = try W08R.gikh(["to-hybrid", "b", "-o", "c"], in: work)
        #expect(toC.status == 0, "\(program.name): to-hybrid: \(toC)", sourceLocation: sourceLocation)
        let backB = try W08R.gikh(["to-yiddish", "c/main.swift"], in: work)
        #expect(backB.status == 0, "\(program.name): C→B: \(backB)", sourceLocation: sourceLocation)
        #expect(
            Array(backB.standardOutput.utf8) == (try bytes(modeB)), "\(program.name): B→C→B is not byte-exact",
            sourceLocation: sourceLocation)

        let verified = try W08R.gikh(["verify", "b"], in: work)
        #expect(verified.status == 0, "\(program.name): verify: \(verified)", sourceLocation: sourceLocation)

        let english = try englishPrints(program.source, in: work)
        #expect(
            values(english) == values(program.prints), "\(program.name): the English program prints \(english.debugDescription)",
            sourceLocation: sourceLocation)
        if let printed = try gikhPrints("b", in: work, program.name, sourceLocation: sourceLocation) {
            #expect(
                values(printed) == values(program.prints),
                "\(program.name): the program compiled from Mode B prints \(printed.debugDescription)",
                sourceLocation: sourceLocation)
        }
        return try text(modeB)
    }
}
