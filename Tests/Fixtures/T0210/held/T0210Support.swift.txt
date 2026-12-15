// Task 0210 (the second review of part 2 of the spelling pass, evidence/W09/0206-review.md; the
// orchestrator's rulings on it, to be recorded as D-0160): what the held suites T0210_* share.
//
// They build on the support code of the T0206 and T0189 suites (`T0206`, `T0189`) and of the
// locked suites (`W08R`, `expectScalars`) and keep their conventions: almost everything goes
// through the `gikh` of this build, each test in a new temporary directory; made-up fixture words
// are written with plain Hebrew letters; every point, maqaf, gershayim and invisible character is a
// `\u{…}` escape or a code point; words of the real lexicon and of the compiled tables are read
// when a test runs; texts are compared by Unicode scalars or bytes, never with `String ==`.
//
// A test named `control_…` passes on the reviewed tree (commit 4cdba7ab, change qlkplpsvrnkr) and
// must pass after the changes; every other test fails there, a parameterized one in every argument.

import Foundation
import GikhCore
import Testing

enum T0210 {

    static func work(_ label: String) throws -> URL { try W08R.temporaryDirectory("t0210-\(label)") }

    // MARK: Letters

    /// Non-final letter → its final form (כ מ נ פ צ → ך ם ן ף ץ).
    static let finalOfNonFinal: [UInt32: UInt32] = [
        0x05DB: 0x05DA, 0x05DE: 0x05DD, 0x05E0: 0x05DF, 0x05E4: 0x05E3, 0x05E6: 0x05E5,
    ]

    /// A Hebrew letter (the ligatures included).
    static func isLetter(_ value: UInt32) -> Bool { (0x05D0...0x05EA).contains(value) || (0x05F0...0x05F2).contains(value) }

    /// A Hebrew letter or a point: what a Yiddish word is written with.
    static func isWordScalar(_ value: UInt32) -> Bool {
        isLetter(value) || ((0x05B0...0x05C7).contains(value) && value != 0x05BE && value != 0x05C0 && value != 0x05C3 && value != 0x05C6)
    }

    /// True if `text` is one Yiddish word: letters and points only, at least one letter.
    static func isOneWord(_ text: String) -> Bool {
        let v = T0189.values(text)
        return !v.isEmpty && v.allSatisfy(isWordScalar) && v.contains(where: isLetter)
    }

    static func letterCount(_ word: String) -> Int { T0189.values(word).filter(isLetter).count }

    /// True if `word` has two letters or more and its last scalar is a bare כ מ נ פ צ (no point
    /// after it): the typing the last-letter rule is about.
    static func endsInABareNonFinalLetter(_ word: String) -> Bool {
        guard let last = T0189.values(word).last else { return false }
        return finalOfNonFinal[last] != nil && letterCount(word) >= 2
    }

    /// `word`, which ends in a bare כ מ נ פ צ, with that letter in its final form: what the
    /// last-letter rule alone would make of it.
    static func withFinalLastLetter(_ word: String) -> String {
        var v = T0189.values(word)
        if let last = v.last, let final = finalOfNonFinal[last] { v[v.count - 1] = final }
        return T0189.string(v)
    }

    /// True if the scalars of `word` stand in `text` as a whole word: the scalar before and the
    /// scalar after are no Hebrew letter and no point. (So the word with one more point, or with a
    /// letter more, is not taken for it.)
    static func holdsWord(_ text: String, _ word: String) -> Bool {
        let t = T0189.values(text)
        let w = T0189.values(word)
        guard !w.isEmpty, t.count >= w.count else { return false }
        for start in 0...(t.count - w.count) where Array(t[start..<(start + w.count)]) == w {
            let before = start == 0 ? UInt32(0x20) : t[start - 1]
            let after = start + w.count == t.count ? UInt32(0x20) : t[start + w.count]
            if !isWordScalar(before) && !isWordScalar(after) { return true }
        }
        return false
    }

    // MARK: Lines of a command's output

    static func lines(_ output: String) -> [String] {
        output.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
    }

    /// The lines of `output` that name `<file>:<line>:<column>` (anywhere in the line, followed by
    /// something that is no digit) for a column of `columns`.
    static func lines(_ output: String, naming file: String, line: Int, columns: ClosedRange<Int>) -> [String] {
        lines(output).filter { T0206.mentions($0, file: file, line: line, columns: columns) }
    }

    /// The lines of `output` that start with `<file>:` (a place in that file).
    static func lines(_ output: String, startingWith file: String) -> [String] {
        let prefix = T0189.values(file + ":")
        return lines(output).filter { Array(T0189.values($0).prefix(prefix.count)) == prefix }
    }

    // MARK: Files

    /// Every regular file under `root` with its bytes, by path relative to `root`.
    static func snapshot(_ root: URL) throws -> [String: [UInt8]] {
        var result: [String: [UInt8]] = [:]
        guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else {
            return result
        }
        let base = root.standardizedFileURL.path
        for case let url as URL in enumerator {
            guard (try url.resourceValues(forKeys: [.isRegularFileKey])).isRegularFile == true else { continue }
            let path = url.standardizedFileURL.path
            result[String(path.dropFirst(base.count + 1))] = try T0189.bytes(url)
        }
        return result
    }

    static func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    /// The fixture project dictionary: `<directory>/לעקסיקאן.yaml` with one entry per line from
    /// line 3 (`format: 1` on line 1, `names:` on line 2). Returns the file.
    @discardableResult
    static func writeProjectDictionary(_ entries: [(namespace: String, english: String, yiddish: String)], in directory: URL) throws -> URL {
        let file = directory.appending(path: ProjectDictionary.fileName)
        let body = entries.map { "  - {namespace: \($0.namespace), english: \($0.english), yiddish: \($0.yiddish)}\n" }.joined()
        try T0189.write("format: 1\nnames:\n" + body, file)
        return file
    }

    // MARK: fmt of one name

    /// A file that declares the name `name` on line 1 and uses it on line 2; it prints `1`.
    static func program(_ name: String) throws -> String {
        "\(try T0206.letWord()) \(name) = 1\n\(try printWord())(\(name))\n"
    }

    /// The real lexicon's word for `print`, read once (loading the lexicon for every file of a
    /// test over a thousand words would take minutes).
    static func printWord() throws -> String { try #require(printWordRead, "the real lexicon has no word for print") }

    private static let printWordRead: String? = try? T0206.printWord()

    /// What `gikh fmt` makes of ``program(_:)`` with the name `typed`: the exit status, the whole
    /// file afterwards, and the name as it stands on line 1 afterwards (markers left out; with its
    /// backticks if it has them).
    struct Formatted {
        var result: W08R.ProcessResult
        var text: String
        var name: String
    }

    static func fmt(name typed: String) throws -> Formatted {
        let got = try T0206.fmt(try program(typed))
        // Line 1 without markers is `<let> <name> = 1`.
        let first = T0189.values(T0189.bare(got.text)).split(separator: 0x0A, omittingEmptySubsequences: false).first.map(Array.init) ?? []
        let prefix = T0189.values(try T0206.letWord() + " ")
        let suffix = T0189.values(" = 1")
        var name = ""
        if first.count >= prefix.count + suffix.count, Array(first.prefix(prefix.count)) == prefix, Array(first.suffix(suffix.count)) == suffix {
            name = T0189.string(Array(first[prefix.count..<(first.count - suffix.count)]))
        }
        return Formatted(result: got.result, text: got.text, name: name)
    }

    /// The file in `gikh fmt` form in which the name is typed `typed` wherever it stands: `fmt` of
    /// the program, with the name `fmt` wrote put back to `typed`. When `fmt` leaves the name, this
    /// is the file `fmt` writes.
    static func fileInFmtForm(typed: String, formatted: Formatted) throws -> String {
        if T0189.same(formatted.name, typed) { return formatted.text }
        let text = T0206.replacing(formatted.name, with: typed, in: formatted.text)
        try #require(T0206.places(of: typed, in: text).count >= 2, "the typed name is not in the file")
        return text
    }

    // MARK: The three build commands

    enum BuildCommand: String, Sendable, CaseIterable, CustomTestStringConvertible {
        case compile
        case transpileForBuild = "transpile-for-build"
        case toHybrid = "to-hybrid"
        var testDescription: String { rawValue }
    }

    /// Runs one build command on `x.gikh` (the text `text`) in a new directory. `wrote` says
    /// whether it wrote its output (the program, the Swift file); `printed` is what the compiled
    /// program prints (`compile` only, when it was built).
    struct Built {
        var result: W08R.ProcessResult
        var wrote: Bool
        var printed: String?
    }

    static func build(_ command: BuildCommand, _ text: String) throws -> Built {
        let work = try work("build")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(text, work.appending(path: "x.gikh"))
        switch command {
        case .compile:
            let result = try W08R.gikh(["compile", "x.gikh", "-o", "program"], in: work)
            let program = work.appending(path: "program")
            var printed: String?
            if result.status == 0, exists(program) {
                let ran = try W08R.run(program, [], in: work)
                if ran.status == 0 { printed = ran.standardOutput }
            }
            return Built(result: result, wrote: exists(program), printed: printed)
        case .transpileForBuild:
            let result = try W08R.gikh(["transpile-for-build", "x.gikh", "out.swift"], in: work)
            return Built(result: result, wrote: exists(work.appending(path: "out.swift")), printed: nil)
        case .toHybrid:
            let result = try W08R.gikh(["to-hybrid", "x.gikh", "-o", "c"], in: work)
            return Built(result: result, wrote: exists(work.appending(path: "c/x.swift")), printed: nil)
        }
    }

    // MARK: Standard input

    /// `gikh fmt -` with `text` on standard input.
    static func fmtStandardInput(_ text: String) throws -> W08R.ProcessResult {
        let work = try work("stdin")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(text, work.appending(path: "input"))
        return try W08R.run(
            URL(filePath: "/bin/sh"), ["-c", "exec \"$0\" fmt - < input", try W08R.gikhExecutable().path], in: work)
    }
}
