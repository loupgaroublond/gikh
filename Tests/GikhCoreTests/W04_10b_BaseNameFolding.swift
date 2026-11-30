// Task 0113 (follow-up 1 of evidence/W04/0016-review.md), D-0067: two `.gikh` stems clash exactly
// when their generated `<stem>.swift` files would be one file on the volume. The locked tests in
// W04_10_BaseNames.swift pass an implementation that only lowercases; these pin full case folding
// (and that nothing beyond case and canonical equivalence is folded).
//
// Every pair is checked three ways, and all three must agree:
//   1. the fixed expected answer written below (measured on this machine's APFS volume, macOS 27);
//   2. what the file system does at test time: `<a>.swift` is created in a fresh temporary
//      directory, then `<b>.swift` is looked up and written, and the directory is listed;
//   3. `GikhBaseNames.problems(inGikhFiles:)` on `/t/A/<a>.gikh` and `/t/B/<b>.gikh`.
// If the volume behaves differently from (1), the test fails and says so, instead of silently
// changing what it checks. Such a volume (for example a case-sensitive one) needs a decision
// (D-0067 is tentative on exactly that), not an edit to this file.
//
// Uses only the public API of W04_10_BaseNames.swift. Report: evidence/W04/0113-tests-report.md.

import Foundation
import Testing
import GikhCore

@Suite struct W04_10b_BaseNameFolding {

    struct Pair: Sendable, CustomTestStringConvertible {
        let label: String
        let a: String
        let b: String
        /// True when the volume treats `<a>.swift` and `<b>.swift` as one file.
        let oneFile: Bool
        var testDescription: String { "\(label): \(hexScalars(a)) / \(hexScalars(b))" }
    }

    static let pairs: [Pair] = [
        // One file: full case folding, beyond `lowercased()`.
        Pair(label: "sharp s and ss", a: "\u{00DF}", b: "ss", oneFile: true),
        Pair(label: "sharp s and SS", a: "\u{00DF}", b: "SS", oneFile: true),
        Pair(label: "sharp s and capital sharp s", a: "\u{00DF}", b: "\u{1E9E}", oneFile: true),
        Pair(label: "capital sharp s and ss", a: "\u{1E9E}", b: "ss", oneFile: true),
        Pair(label: "ligature fi and fi", a: "\u{FB01}", b: "fi", oneFile: true),
        Pair(label: "ligature fi and FI", a: "\u{FB01}", b: "FI", oneFile: true),
        Pair(label: "ligature ff and ff", a: "\u{FB00}", b: "ff", oneFile: true),
        Pair(label: "long s and s", a: "\u{017F}", b: "s", oneFile: true),
        Pair(label: "capital sigma and final sigma", a: "\u{03A3}", b: "\u{03C2}", oneFile: true),
        Pair(label: "sigma and final sigma", a: "\u{03C3}", b: "\u{03C2}", oneFile: true),
        Pair(label: "n preceded by apostrophe and its decomposition", a: "\u{0149}", b: "\u{02BC}n", oneFile: true),
        // One file: case pairs that `lowercased()` also gets right.
        Pair(label: "Kelvin sign and k", a: "\u{212A}", b: "k", oneFile: true),
        Pair(label: "Angstrom sign and a with ring", a: "\u{212B}", b: "\u{00E5}", oneFile: true),
        Pair(label: "Ohm sign and omega", a: "\u{2126}", b: "\u{03C9}", oneFile: true),
        Pair(label: "capital sigma and sigma", a: "\u{03A3}", b: "\u{03C3}", oneFile: true),
        Pair(label: "title-case Dz and dz", a: "\u{01C5}", b: "\u{01C6}", oneFile: true),
        Pair(label: "title-case Dz and DZ", a: "\u{01C5}", b: "\u{01C4}", oneFile: true),
        Pair(label: "alpha with ypogegrammeni and its capital", a: "\u{1FB3}", b: "\u{1FBC}", oneFile: true),
        Pair(label: "Roman numeral one, upper and lower", a: "\u{2160}", b: "\u{2170}", oneFile: true),
        Pair(label: "fullwidth A and fullwidth a", a: "\u{FF21}", b: "\u{FF41}", oneFile: true),
        Pair(label: "circled a and circled A", a: "\u{24D0}", b: "\u{24B6}", oneFile: true),
        Pair(label: "capital I with dot and i with combining dot", a: "\u{0130}", b: "i\u{0307}", oneFile: true),
        Pair(label: "Yiddish pasekh alef and its decomposition", a: "\u{FB2E}", b: "\u{05D0}\u{05B7}", oneFile: true),
        // Two files: no Turkish (locale) folding.
        Pair(label: "capital I with dot and i", a: "\u{0130}", b: "i", oneFile: false),
        Pair(label: "dotless i and I", a: "\u{0131}", b: "I", oneFile: false),
        Pair(label: "dotless i and i", a: "\u{0131}", b: "i", oneFile: false),
        // Two files: no compatibility, width or diacritic folding.
        Pair(label: "A and fullwidth A", a: "A", b: "\u{FF21}", oneFile: false),
        Pair(label: "Roman numeral one and I", a: "\u{2160}", b: "I", oneFile: false),
        Pair(label: "title-case Lj and lj", a: "\u{01C8}", b: "lj", oneFile: false),
        Pair(label: "e and e with acute", a: "e", b: "\u{00E9}", oneFile: false),
        Pair(label: "alef and pasekh alef", a: "\u{05D0}", b: "\u{05D0}\u{05B7}", oneFile: false),
        Pair(label: "bet with dagesh (presentation form) and bet", a: "\u{FB31}", b: "\u{05D1}", oneFile: false),
    ]

    /// Whether this volume makes `<a>.swift` and `<b>.swift` one file, measured in a fresh
    /// temporary directory: create the first, look up and write the second, count the entries.
    /// Nil (with an issue recorded) when the probe itself fails or is inconsistent.
    static func volumeMakesOneFile(_ a: String, _ b: String) -> Bool? {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("gikh-W04_10b-\(UUID().uuidString)", isDirectory: true)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: false)
            defer { try? fm.removeItem(at: dir) }
            let fileA = dir.appendingPathComponent(a + ".swift"), fileB = dir.appendingPathComponent(b + ".swift")
            try Data("a".utf8).write(to: fileA)
            let exists = fm.fileExists(atPath: fileB.path)
            try Data("b".utf8).write(to: fileB)
            let entries = try fm.contentsOfDirectory(atPath: dir.path).count
            let contentOfA = try String(decoding: Data(contentsOf: fileA), as: UTF8.self)
            let one = exists && entries == 1 && contentOfA == "b"
            let two = !exists && entries == 2 && contentOfA == "a"
            guard one || two else {
                Issue.record("inconsistent probe: exists=\(exists) entries=\(entries) a=\(contentOfA)")
                return nil
            }
            return one
        } catch {
            Issue.record("the file-system probe failed: \(error)")
            return nil
        }
    }

    @Test(arguments: pairs)
    func twoStemsClashExactlyWhenTheVolumeMakesTheirGeneratedFilesOne(_ p: Pair) throws {
        let measured = try #require(Self.volumeMakesOneFile(p.a, p.b) as Bool?)
        #expect(
            measured == p.oneFile,
            """
            this volume (\(FileManager.default.temporaryDirectory.path)) \(measured ? "makes" : "does not make") \
            \(hexScalars(p.a)).swift and \(hexScalars(p.b)).swift one file, unlike the APFS volume the expectation \
            was measured on; the pair's meaning is a decision (D-0067), not an edit to this test
            """)
        let paths = ["/t/A/\(p.a).gikh", "/t/B/\(p.b).gikh"]
        let problems = GikhBaseNames.problems(inGikhFiles: paths)
        let expected: [GikhBaseNameProblem] = p.oneFile ? [.sameBaseName(paths)] : []
        #expect(
            problems.map(\.description).map(hexScalars) == expected.map(\.description).map(hexScalars),
            "\(p.label): the check says \(problems.isEmpty ? "no clash" : "clash"); expected \(p.oneFile ? "clash" : "no clash")")
    }

    @Test func clashesFoundOnlyByFullFoldingAreGroupedWithTheirOthers() {
        // Four spellings of one name in one group, in input order; an unrelated name stays out.
        let paths = ["/t/A/stra\u{00DF}e.gikh", "/t/B/STRASSE.gikh", "/t/main.gikh", "/t/C/stra\u{017F}\u{017F}e.gikh", "/t/D/Stra\u{1E9E}e.gikh"]
        let got = GikhBaseNames.problems(inGikhFiles: paths).map(\.description).map(hexScalars)
        let want = [GikhBaseNameProblem.sameBaseName([paths[0], paths[1], paths[3], paths[4]])].map(\.description).map(hexScalars)
        #expect(got == want)
    }
}
