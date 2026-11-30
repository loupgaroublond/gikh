// W08.2: `gikh lexicon --scan` lists every name with a Latin letter in `.gikh` files (TL §5.3).
// Plan: docs/w08-test-plan.md section 3.1. Fixtures: Tests/Fixtures/W08/lexicon/scan/src.

import Foundation
import Testing
import GikhCore

@Suite struct W08_2_Scan {

    /// The keyword table of the plan: `import`, `let`, `func`, `return`.
    static func keywords() throws -> KeywordTable {
        try KeywordTable(rows: [
            KeywordRow(english: "import", yiddish: "אימפארט", tier: .canonical),
            KeywordRow(english: "let", yiddish: "לאז", tier: .canonical),
            KeywordRow(english: "func", yiddish: "פונקציע", tier: .canonical),
            KeywordRow(english: "return", yiddish: "צוריק", tier: .canonical),
        ])
    }

    /// The files of `lexicon/scan/src` that `--scan src` reads, in path order, with the labels
    /// the command prints. (`.hidden/e.gikh` and `f.swift` are skipped by the command.)
    static let files: [(path: String, label: String)] = [
        ("lexicon/scan/src/a.gikh", "src/a.gikh"),
        ("lexicon/scan/src/sub/b.gikh", "src/sub/b.gikh"),
        ("lexicon/scan/src/sub/c.gikh", "src/sub/c.gikh"),
    ]

    static func scanAll() throws -> [UntranslatedName] {
        let table = try keywords()
        var all: [UntranslatedName] = []
        for file in files {
            all += try UntranslatedNameScanner.scan(try W08.text(file.path), file: file.label, keywords: table)
        }
        return all
    }

    /// The name lines of the plan's expected output (everything before the summary line).
    static let expectedLines: [String] = [
        "src/a.gikh:5:16: uppercased",
        "src/sub/b.gikh:1:1: func",
        "src/sub/b.gikh:1:6: main",
        "src/sub/b.gikh:2:9: x",
        "src/sub/b.gikh:2:13: URL",
        "src/sub/b.gikh:2:17: fileURLWithPath",
        "src/sub/b.gikh:3:5: print",
        "src/sub/b.gikh:3:11: x",
        "src/sub/b.gikh:3:13: path",
        "src/sub/b.gikh:3:27: foo\(maqaf)זיצונג",
    ]

    @Test func eachFilesNamesAndPositionsAreTheExpectedOnes() throws {
        let table = try Self.keywords()
        var seen: [String] = []
        for file in Self.files {
            let names = try UntranslatedNameScanner.scan(try W08.text(file.path), file: file.label, keywords: table)
            seen += names.map(\.text)
            for name in names { expectScalars(name.file, file.label) }
        }
        #expect(seen.count == Self.expectedLines.count)
        for (index, pair) in zip(seen, Self.expectedLines).enumerated() {
            expectTextBytes(pair.0, pair.1, "name \(index + 1)")
        }
    }

    @Test func aGikhFileWithOnlyYiddishNamesHasNone() throws {
        let names = try UntranslatedNameScanner.scan(
            try W08.text("lexicon/scan/src/sub/c.gikh"), file: "src/sub/c.gikh", keywords: try Self.keywords())
        #expect(names.isEmpty)
    }

    @Test func theFieldsOfOneNameAreThePositionAndTheTokenText() throws {
        let names = try Self.scanAll()
        let path = try #require(names.first { $0.name == "path" })
        #expect(path.line == 3)
        #expect(path.column == 13)
        expectScalars(path.file, "src/sub/b.gikh")
        let hyphenated = try #require(names.first { $0.line == 3 && $0.column == 27 })
        expectScalars(hyphenated.name, "foo\(maqaf)זיצונג")
    }

    @Test func theSummaryLineCountsNamesDistinctNamesAndFiles() throws {
        let names = try Self.scanAll()
        #expect(names.count == 10)
        expectTextBytes(
            UntranslatedNameScanner.summary(names, fileCount: 3), "10 untranslated names (9 distinct) in 2 of 3 files",
            "summary")
    }

    @Test func theSummaryOfNothingIsAllZeros() {
        expectTextBytes(
            UntranslatedNameScanner.summary([], fileCount: 1), "0 untranslated names (0 distinct) in 0 of 1 files",
            "empty summary")
    }

    @Test func stringTextCommentsAndRegexLiteralsAreNotLookedAt() throws {
        // a.gikh has Latin in a string and in a `// TODO:` comment; b.gikh in a block comment and
        // a regex literal. None of these is reported.
        let names = try Self.scanAll()
        for name in names {
            #expect(!["Hello", "world", "TODO", "English", "comment", "block", "Latin", "z"].contains(name.name))
        }
    }

    // MARK: isLatinLetter

    @Test(arguments: [
        "a" as Unicode.Scalar, "Z", "\u{00E9}", "\u{0142}",
    ])
    func latinLettersAreLatin(_ scalar: Unicode.Scalar) {
        #expect(UntranslatedNameScanner.isLatinLetter(scalar))
    }

    @Test(arguments: [
        "\u{05D0}" as Unicode.Scalar, "\u{05BE}", "1", "_",
    ])
    func otherScalarsAreNot(_ scalar: Unicode.Scalar) {
        #expect(!UntranslatedNameScanner.isLatinLetter(scalar))
    }
}
