// Task 0210: the parts of the rule "`gikh fmt` never joins two names" (D-0158 item 2, D-0159
// item 4) that the second review found untested (evidence/W09/0206-review.md §3). Every test here
// passes on the reviewed tree and kills one surviving mutant of the review's table:
//
// - m10: two spellings of a name that come out alike (a recorded variant and its official spelling)
//   are two names, wherever they are declared.
// - m11: a spelling that is only used and whose last letter is not final is the same name typed
//   carelessly, and `fmt` puts it right (D-0159 item 4; the build no longer refuses such a
//   spelling, D-0162 item 1, so only `fmt`'s own rule is pinned here).
// - m07: a keyword typed another way never counts.
//
// Comments corrected by task 0212; no test was changed.
// - m23, m25, m26: `gikh fmt -`, `gikh to-english` and `gikh to-yiddish` of a Mode B file that
//   would be joined write nothing and exit non-zero.
//
// The run of each mutant is evidence/W09/0210-mutation-run.md.

import Foundation
import GikhCore
import Testing

@Suite struct T0210_5_JoinRule {

    typealias Pair = T0206_3_FmtNeverJoinsNames.Pair

    static func refusedPairs() throws -> [Pair] {
        let fixed = T0206_3_FmtNeverJoinsNames.fixedPairs
        // A final form, an invisible character, a pair in backticks, and the recorded variant.
        return [fixed[2], fixed[7], fixed[12], try T0206_3_FmtNeverJoinsNames.ligaturePair()]
    }

    /// True if `output` names, by `:<line>:<column>` (after whatever the command calls the file),
    /// a place inside an occurrence of `name` that is not also the start of an occurrence of
    /// `other`.
    static func saysWhere(_ output: String, name: String, other: String, in text: String, file: String = "") -> Bool {
        let length = name.unicodeScalars.count
        let others = Set(T0206.places(of: other, in: text))
        return T0206.places(of: name, in: text).filter { !others.contains($0) }.contains {
            T0206.mentions(output, file: file, line: $0.line, columns: $0.column...($0.column + length - 1))
        }
    }

    static func expectBothPlaces(
        _ output: String, _ pair: Pair, in text: String, file: String = "", _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(
            saysWhere(output, name: pair.first, other: pair.second, in: text, file: file)
                && saysWhere(output, name: pair.second, other: pair.first, in: text, file: file),
            "\(context): the two places are not named: \(output)", sourceLocation: sourceLocation)
    }

    // MARK: m10: both spellings are names

    enum Declared: String, Sendable, CaseIterable, CustomTestStringConvertible {
        case neither = "neither declared"
        case theVariant = "the variant declared"
        case theOfficialSpelling = "the official spelling declared"
        case neitherInTwoFunctions = "neither declared, used in two functions"
        var testDescription: String { rawValue }
    }

    /// A recorded variant and its official spelling in one file, not both declared there: the build
    /// takes both as names, so a program that builds may hold both as two names declared
    /// elsewhere. `gikh fmt` refuses, leaves the file and names both places.
    @Test(arguments: Declared.allCases)
    func control_twoSpellingsTheBuildAcceptsAreTwoNamesWhereverTheyAreDeclared(declared: Declared) throws {
        let pair = try T0206_3_FmtNeverJoinsNames.ligaturePair()
        let letWord = try T0206.letWord()
        let printWord = try T0210.printWord()
        let funcWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "func"))
        let text: String
        switch declared {
        case .neither: text = "\(printWord)(\(pair.first), \(pair.second))\n"
        case .theVariant: text = "\(letWord) \(pair.first) = 1\n\(printWord)(\(pair.first), \(pair.second))\n"
        case .theOfficialSpelling: text = "\(letWord) \(pair.second) = 2\n\(printWord)(\(pair.first), \(pair.second))\n"
        case .neitherInTwoFunctions:
            text = "\(funcWord) הוז() {\n    \(printWord)(\(pair.first))\n}\n\(funcWord) חטי() {\n    \(printWord)(\(pair.second))\n}\n"
        }
        let got = try T0206.fmt(text)
        #expect(got.result.status != 0, "\(declared): \(got.result)")
        #expect(Array(got.text.utf8) == Array(text.utf8), "\(declared): the file was changed")
        Self.expectBothPlaces(got.result.standardError + got.result.standardOutput, pair, in: text, file: "x.gikh", "\(declared)")
    }

    // MARK: m11: a careless spelling that is only used is put right

    /// Where a spelling whose last letter is not final is only used, or is the only declared
    /// spelling, beside the official spelling of the same name, `gikh fmt` takes it as the same
    /// name: it puts the file right, exit 0, byte for byte like the file typed in official form.
    /// (Whether this rule stays now that the build takes `נעצ` and `נעץ` as two names is open;
    /// see the report of task 0212.)
    @Test func control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared() throws {
        let letWord = try T0206.letWord()
        let printWord = try T0210.printWord()
        for word in T0189_1_FinalForms.madeUp {
            let nonFinal = try T0189.withNonFinalLastLetter(word)
            let files: [(name: String, typed: String, official: String)] = [
                (
                    "only used, the official spelling declared",
                    "\(letWord) \(word) = 1\n\(printWord)(\(nonFinal), \(word))\n", "\(letWord) \(word) = 1\n\(printWord)(\(word), \(word))\n"
                ),
                ("both only used", "\(printWord)(\(nonFinal), \(word))\n", "\(printWord)(\(word), \(word))\n"),
                (
                    "declared, the official spelling only used",
                    "\(letWord) \(nonFinal) = 1\n\(printWord)(\(nonFinal), \(word))\n", "\(letWord) \(word) = 1\n\(printWord)(\(word), \(word))\n"
                ),
                (
                    "in a name of two words",
                    "\(letWord) \(word)\(T0189.maqaf)הוז = 1\n\(printWord)(\(nonFinal)\(T0189.maqaf)הוז)\n",
                    "\(letWord) \(word)\(T0189.maqaf)הוז = 1\n\(printWord)(\(word)\(T0189.maqaf)הוז)\n"
                ),
            ]
            for file in files {
                let expected = try T0206.official(file.official)
                let got = try T0206.fmt(file.typed)
                #expect(got.result.status == 0, "\(word), \(file.name): \(got.result)")
                #expect(Array(got.text.utf8) == Array(expected.utf8), "\(word), \(file.name): \(T0189.values(got.text).map(T0206.hex))")
            }
        }
    }

    // MARK: m07: a keyword never counts

    /// The keywords whose word holds a ligature and whose typing with two letters is a recorded
    /// variant: two typings of one keyword.
    static func keywordsWithTwoTypings() -> [(english: String, official: String, twoLetters: String)] {
        KeywordTable.compiled.rows.compactMap { row in
            guard T0210.isOneWord(row.yiddish) else { return nil }
            let twoLetters = T0206.writingTwoLetters(row.yiddish)
            guard !T0189.same(twoLetters, row.yiddish),
                SpellingTable.compiled.official(forVariant: twoLetters).map({ T0189.same($0, row.yiddish) }) ?? false
            else { return nil }
            return (row.english, row.yiddish, twoLetters)
        }
    }

    /// Each such keyword typed both ways in one text: the formatter writes both as the keyword and
    /// finds no two names.
    @Test func control_aKeywordTypedTwoWaysIsNoPairOfNames() throws {
        let keywords = Self.keywordsWithTwoTypings()
        try #require(!keywords.isEmpty, "no keyword's word holds a ligature with a recorded two-letter typing")
        for keyword in keywords {
            let typed = "\(keyword.official) הוז\n\(keyword.twoLetters) חטי\n"
            let official = "\(keyword.official) הוז\n\(keyword.official) חטי\n"
            let got = try ModeBFormatter.format(typed, spellings: .compiled, keywords: .compiled)
            #expect(got.joinedNames.isEmpty, "\(keyword.english): \(got.joinedNames)")
            expectScalars(
                got.text, try ModeBFormatter.format(official, spellings: .compiled, keywords: .compiled).text,
                "\(keyword.english): the text with both typings, formatted:")
        }
    }

    /// `private` typed with its ligature and with two letters in one program: `gikh fmt` formats
    /// the file (exit 0, the bytes of the file typed with the keyword's word twice), and the
    /// program runs.
    @Test func control_fmtFormatsAFileWithAKeywordTypedTwoWays() throws {
        let keyword = try #require(Self.keywordsWithTwoTypings().first { $0.english == "private" }, "private has no two-letter typing")
        let letWord = try T0206.letWord()
        let printWord = try T0210.printWord()
        func program(_ second: String) -> String {
            "\(keyword.official) \(letWord) הוז = 1\n\(second) \(letWord) חטי = 2\n\(printWord)(הוז, חטי)\n"
        }
        let expected = try T0206.official(program(keyword.official))
        let work = try T0210.work("keyword")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.write(program(keyword.twoLetters), work.appending(path: "x.gikh"))
        let result = try W08R.gikh(["fmt", "x.gikh"], in: work)
        #expect(result.status == 0, "\(result)")
        #expect(try T0189.bytes(work.appending(path: "x.gikh")) == Array(expected.utf8), "the file is not the one typed with the keyword's word")
        let printed = try #require(try T0189.gikhPrints("x.gikh", in: work, "the formatted program"))
        expectScalars(printed, "1 2\n", "the formatted program prints")
    }

    // MARK: m23: gikh fmt -

    /// `gikh fmt -` of a text in which two names would be joined: non-zero, nothing on standard
    /// output, both places named.
    @Test func control_fmtOfStandardInputWritesNothingWhenItWouldJoinTwoNames() throws {
        for pair in try Self.refusedPairs() {
            let text = try T0206_3_FmtNeverJoinsNames.file(pair.first, pair.second)
            let result = try T0210.fmtStandardInput(text)
            #expect(result.status != 0, "\(pair.kind): \(result)")
            #expect(result.standardOutput.isEmpty, "\(pair.kind): something was written to standard output: \(result)")
            Self.expectBothPlaces(result.standardError, pair, in: text, pair.kind)
        }
    }

    /// And of a text with one of the two names only: exit 0, and standard output is what `gikh fmt`
    /// writes into the file.
    @Test func control_fmtOfStandardInputFormatsATextInWhichNothingIsJoined() throws {
        for pair in try Self.refusedPairs() {
            let text = try T0206_3_FmtNeverJoinsNames.file(pair.first, "הוז")
            let result = try T0210.fmtStandardInput(text)
            #expect(result.status == 0, "\(pair.kind): \(result)")
            let file = try T0206.fmt(text)
            #expect(Array(result.standardOutput.utf8) == Array(file.text.utf8), "\(pair.kind): standard output is not the formatted file")
        }
    }

    // MARK: m25, m26: to-english and to-yiddish of a Mode B file

    enum Converter: String, Sendable, CaseIterable, CustomTestStringConvertible {
        case toEnglish = "to-english"
        case toYiddish = "to-yiddish"
        var written: String { self == .toEnglish ? "out/x.swift" : "out/x.gikh" }
        var testDescription: String { rawValue }
    }

    /// `gikh to-english` and `gikh to-yiddish` of a Mode B file in which two names would be joined
    /// (they format on their way): non-zero, no file written with `-o`, nothing on standard output
    /// without it, the input untouched, both places named.
    @Test(arguments: Converter.allCases)
    func control_convertingAModeBFileWritesNothingWhenItWouldJoinTwoNames(converter: Converter) throws {
        for pair in try Self.refusedPairs() {
            let text = try T0206_3_FmtNeverJoinsNames.file(pair.first, pair.second)
            let work = try T0210.work("convert")
            defer { try? FileManager.default.removeItem(at: work) }
            try T0189.write(text, work.appending(path: "x.gikh"))
            let toDirectory = try W08R.gikh([converter.rawValue, "x.gikh", "-o", "out"], in: work)
            #expect(toDirectory.status != 0, "\(converter), \(pair.kind): \(toDirectory)")
            #expect(try T0210.snapshot(work.appending(path: "out")).isEmpty, "\(converter), \(pair.kind): a file was written")
            Self.expectBothPlaces(toDirectory.standardError, pair, in: text, file: "x.gikh", "\(converter), \(pair.kind)")
            let toStandardOutput = try W08R.gikh([converter.rawValue, "x.gikh"], in: work)
            #expect(toStandardOutput.status != 0, "\(converter), \(pair.kind): \(toStandardOutput)")
            #expect(toStandardOutput.standardOutput.isEmpty, "\(converter), \(pair.kind): something was written to standard output")
            Self.expectBothPlaces(toStandardOutput.standardError, pair, in: text, file: "x.gikh", "\(converter), \(pair.kind)")
            #expect(try T0189.bytes(work.appending(path: "x.gikh")) == Array(text.utf8), "\(converter), \(pair.kind): the input was changed")
        }
    }

    /// The same file with one of the two names only is converted: the file is written.
    @Test(arguments: Converter.allCases)
    func control_convertingAModeBFileInWhichNothingIsJoinedWritesIt(converter: Converter) throws {
        for pair in try Self.refusedPairs() {
            let text = try T0206_3_FmtNeverJoinsNames.file(pair.first, "הוז")
            let work = try T0210.work("convert")
            defer { try? FileManager.default.removeItem(at: work) }
            try T0189.write(text, work.appending(path: "x.gikh"))
            let result = try W08R.gikh([converter.rawValue, "x.gikh", "-o", "out"], in: work)
            #expect(T0210.exists(work.appending(path: converter.written)), "\(converter), \(pair.kind): no file was written: \(result)")
            if converter == .toYiddish {
                #expect(result.status == 0, "\(converter), \(pair.kind): \(result)")
                #expect(
                    try T0189.bytes(work.appending(path: converter.written)) == Array(try T0206.fmt(text).text.utf8),
                    "\(converter), \(pair.kind): the file written is not the formatted file")
            }
        }
    }
}
