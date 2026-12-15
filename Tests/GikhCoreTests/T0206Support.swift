// Task 0206 (D-0158; evidence/W09/0189-review.md): what the held suites T0206_* share.
//
// They build on the support code of the T0189 suites (`T0189`, T0189Support.swift) and of the
// locked suites (`W08R`, `expectScalars`), and keep their conventions: almost everything goes
// through the `gikh` of this build, each test in a new temporary directory; made-up fixture words
// are written with plain Hebrew letters; every point, maqaf, gershayim and invisible character is a
// `\u{…}` escape; words of the real lexicon and of the compiled tables are read when a test runs;
// texts are compared by Unicode scalars or bytes, never with `String ==`.
//
// A test named `control_…` passes on the delivered part 2 (commit b4c200c2) and must pass after
// the fixes; every other test fails there.

import Foundation
import GikhCore
import Testing

enum T0206 {

    static func work(_ label: String) throws -> URL { try W08R.temporaryDirectory("t0206-\(label)") }

    static func letWord() throws -> String { try #require(KeywordTable.compiled.yiddish(forEnglish: "let")) }

    /// The real lexicon's word for `print`: the one English word of the fixture programs that the
    /// build must know (ביבליאָטעק's `print`).
    static func printWord() throws -> String {
        try #require(try T0189.realLexicon().entries(english: "print").first?.yiddish)
    }

    static func hex(_ value: UInt32) -> String {
        let digits = String(value, radix: 16, uppercase: true)
        return "U+" + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    // MARK: Places

    struct Place: Hashable, Sendable {
        var line: Int
        var column: Int
    }

    /// Where the scalars of `part` start in `text`: every occurrence, as line and column (1-based,
    /// in scalars, as every `gikh` message counts them).
    static func places(of part: String, in text: String) -> [Place] {
        let t = T0189.values(text)
        let p = T0189.values(part)
        guard !p.isEmpty, t.count >= p.count else { return [] }
        var found: [Place] = []
        var line = 1
        var column = 1
        for start in 0..<t.count {
            if start + p.count <= t.count, Array(t[start..<(start + p.count)]) == p {
                found.append(Place(line: line, column: column))
            }
            if t[start] == 0x0A {
                line += 1
                column = 1
            } else {
                column += 1
            }
        }
        return found
    }

    /// True if `output` holds `<file>:<line>:<column>` followed by something that is not a digit,
    /// for a column of `columns`. `file` may be the end of a longer path (the build commands print
    /// the absolute path).
    static func mentions(_ output: String, file: String, line: Int, columns: ClosedRange<Int>) -> Bool {
        let all = T0189.values(output)
        for column in columns {
            let wanted = T0189.values("\(file):\(line):\(column)")
            guard all.count >= wanted.count else { continue }
            for start in 0...(all.count - wanted.count) where Array(all[start..<(start + wanted.count)]) == wanted {
                let after = start + wanted.count
                if after == all.count || !(0x30...0x39).contains(all[after]) { return true }
            }
        }
        return false
    }

    /// True if `output` names, by `<file>:<line>:<column>`, a place inside an occurrence of the
    /// name `name` in `text` (any of its scalars, any occurrence).
    static func mentionsAPlace(of name: String, in text: String, file: String, output: String) -> Bool {
        let length = name.unicodeScalars.count
        return places(of: name, in: text).contains {
            mentions(output, file: file, line: $0.line, columns: $0.column...($0.column + length - 1))
        }
    }

    /// `text` with every occurrence of the scalars of `old` replaced by `new`.
    static func replacing(_ old: String, with new: String, in text: String) -> String {
        let t = T0189.values(text)
        let o = T0189.values(old)
        let n = T0189.values(new)
        guard !o.isEmpty else { return text }
        var out: [UInt32] = []
        var i = 0
        while i < t.count {
            if i + o.count <= t.count, Array(t[i..<(i + o.count)]) == o {
                out.append(contentsOf: n)
                i += o.count
            } else {
                out.append(t[i])
                i += 1
            }
        }
        return T0189.string(out)
    }

    /// The lines of `output` that hold the scalars of `part`.
    static func lines(_ output: String, holding part: String) -> [String] {
        output.split(separator: "\n", omittingEmptySubsequences: true).map(String.init).filter { T0189.contains($0, part) }
    }

    // MARK: fmt

    /// `gikh fmt x.gikh` on `text` in a new directory: the result and the file's bytes afterwards.
    static func fmt(_ text: String) throws -> (result: W08R.ProcessResult, text: String) {
        let work = try work("fmt")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(text, work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["fmt", "x.gikh"], in: work)
        return (result, try T0189.text(work.appending(path: "x.gikh")))
    }

    /// `gikh fmt` of `text`, which must be accepted: the file in official form.
    static func official(_ text: String, sourceLocation: Testing.SourceLocation = #_sourceLocation) throws -> String {
        let got = try fmt(text)
        try #require(got.result.status == 0, "fmt of the file in official form: \(got.result)", sourceLocation: sourceLocation)
        return got.text
    }

    // MARK: The compiled spelling table

    /// `official` with each ligature written as its two letters (װ → וו, ױ → וי, ײ → יי).
    static func writingTwoLetters(_ official: String) -> String {
        var out: [UInt32] = []
        for value in T0189.values(official) {
            switch value {
            case 0x05F0: out.append(contentsOf: [0x05D5, 0x05D5])
            case 0x05F1: out.append(contentsOf: [0x05D5, 0x05D9])
            case 0x05F2: out.append(contentsOf: [0x05D9, 0x05D9])
            default: out.append(value)
            }
        }
        return T0189.string(out)
    }

    static func isOneWord(_ text: String) -> Bool {
        !text.unicodeScalars.contains { $0.value == 0x05BE || $0.value == 0x05F4 }
    }

    static func isKeywordWord(_ text: String) -> Bool { KeywordTable.compiled.english(forYiddish: text) != nil }

    /// The first row of the compiled spelling table whose variant is the official word with its
    /// ligatures typed as two letters, both one word and neither a keyword's word: a recorded
    /// variant `gikh fmt` rewrites today.
    static func digraphRow() throws -> SpellingRow {
        let row = SpellingTable.compiled.rows.first { row in
            isOneWord(row.official) && isOneWord(row.variant) && !isKeywordWord(row.official) && !isKeywordWord(row.variant)
                && !T0189.same(row.variant, row.official) && T0189.same(writingTwoLetters(row.official), row.variant)
        }
        return try #require(row, "the compiled spelling table has no two-letter variant of a ligature")
    }
}
