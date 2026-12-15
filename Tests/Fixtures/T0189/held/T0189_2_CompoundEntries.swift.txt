// Task 0189, ruling A6 (D-0144 item 2): a lexicon entry may hold a maqaf and stand for ONE English
// word; English to Yiddish writes it; Yiddish to English matches the longest entry first (so
// דורך־פֿאַלן reads back as `fallthrough`, not `throughFall`); the lexicon check reports a name
// that would be written like such an entry. `fallthrough` is דורך־פֿאַלן (the user's word).
//
// This reverses choice 7 of evidence/W02/design-report.md (a lexicon word holds no maqaf).
//
// The fixture lexicon: `over` איבער, `take` נעמען, `count` מנין, `last` לעצט, and the compound
// `takeover` איבער־נעמען, which is written exactly as the name `overTake` would be.
//
// Measured on `9d82ac23` (evidence/W09/0189-red-run.log): the tests named `control_…` pass, every
// other test fails.

import Foundation
import GikhCore
import Testing

@Suite struct T0189_2_CompoundEntries {

    static let over = "איבער"
    static let take = "נעמען"
    static let count = "מנין"
    static let last = "לעצט"
    static let takeover = over + T0189.maqaf + take

    static let words = [
        T0189.entry(over, "over"), T0189.entry(take, "take"), T0189.entry(count, "count"), T0189.entry(last, "last"),
    ]
    /// The compound is entry 5 of the suggested tier, on line 8 of its file.
    static let suggested = words + [T0189.entry(takeover, "takeover")]

    /// דורך־פֿאַלן: ד ו ר ך, maqaf, פ + rafe, א + pasekh, ל, ן.
    static let fallthroughWord = T0189.string([
        0x05D3, 0x05D5, 0x05E8, 0x05DA, 0x05BE, 0x05E4, 0x05BF, 0x05D0, 0x05B7, 0x05DC, 0x05DF,
    ])

    static func j(_ parts: String...) -> String { parts.joined(separator: T0189.maqaf) }

    /// English name, the Yiddish name that stands for it.
    static let names: [(english: String, yiddish: String)] = [
        ("takeover", takeover),
        ("Takeover", T0189.gershayim + takeover),
        ("takeoverCount", j(takeover, count)),
        ("lastTakeover", j(last, takeover)),
        ("lastTakeoverCount", j(last, takeover, count)),
        // The compound is found wherever it stands, the single words around it stay single.
        ("overTakeover", j(over, takeover)),
        ("takeoverOver", j(takeover, over)),
        ("takeoverTake", j(takeover, take)),
        ("takeoverTakeover", j(takeover, takeover)),
        ("_takeover", "_" + takeover),
    ]

    // MARK: The lexicon

    @Test func theLexiconCheckAcceptsACompoundEntry() throws {
        let result = try T0189.check(suggested: Self.suggested)
        #expect(result.status == 0, "\(result)")
        let lexicon = try T0189.loadLexicon(suggested: Self.suggested)
        let entries = lexicon.entries(english: "takeover")
        #expect(entries.count == 1)
        if let entry = entries.first { expectScalars(entry.yiddish, Self.takeover, "the compound entry") }
        #expect(lexicon.containsWord(Self.takeover))
    }

    // MARK: Names, word by word

    @Test func englishToYiddishWritesTheCompound() throws {
        let converter = NameConverter(lexicon: try T0189.loadLexicon(suggested: Self.suggested))
        for name in Self.names {
            let got = converter.toYiddish(name.english)
            expectScalars(got.text, name.yiddish, "toYiddish(\(name.english))")
            #expect(got.issues.isEmpty, "toYiddish(\(name.english)): \(got.issues)")
        }
    }

    @Test func yiddishToEnglishMatchesTheLongestEntryFirst() throws {
        let converter = NameConverter(lexicon: try T0189.loadLexicon(suggested: Self.suggested))
        for name in Self.names {
            let got = converter.toEnglish(name.yiddish)
            expectScalars(got.text, name.english, "toEnglish of the name of \(name.english)")
            #expect(got.issues.isEmpty, "toEnglish of the name of \(name.english): \(got.issues)")
        }
        // The other order is no entry: two words, as before.
        expectScalars(converter.toEnglish(Self.j(Self.take, Self.over)).text, "takeOver", "toEnglish of take, over")
    }

    // MARK: Through the commands

    @Test func theCommandsWriteTheCompoundAndReadItBack() throws {
        for word in [Self.over, Self.take, Self.count, Self.last] {
            try #require(KeywordTable.compiled.english(forYiddish: word) == nil, "\(word) is a keyword")
            try #require(SpellingTable.compiled.official(forVariant: word) == nil, "\(word) is a recorded variant")
        }
        let work = try T0189.work("compound")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.writeLexicon(in: work, suggested: Self.suggested)
        let source = """
            let takeover = 1
            let takeoverCount = takeover
            let lastTakeover = takeoverCount
            struct Takeover {
                var lastTakeoverCount = 2
                var overTakeover = 3
            }
            let take = Takeover().overTakeover
            let over = take

            """
        try T0189.write(source, work.appending(path: "a/main.swift"))
        let toB = try W08R.gikh(["to-yiddish", "a", "-o", "b", "--lexicon", "lex"], in: work)
        try #require(toB.status == 0, "to-yiddish: \(toB)")
        let modeB = T0189.bare(try T0189.text(work.appending(path: "b/main.gikh")))
        let letWord = try #require(KeywordTable.compiled.yiddish(forEnglish: "let"))
        for line in [
            "\(letWord) \(Self.takeover) = 1",
            "\(letWord) \(Self.j(Self.takeover, Self.count)) = \(Self.takeover)",
            "\(letWord) \(Self.j(Self.last, Self.takeover)) = \(Self.j(Self.takeover, Self.count))",
            "\(letWord) \(Self.take) = \(T0189.gershayim)\(Self.takeover)().\(Self.j(Self.over, Self.takeover))",
        ] {
            #expect(T0189.contains(modeB, line + "\n"), "Mode B has no line \(line.debugDescription): \(modeB.debugDescription)")
        }
        #expect(!modeB.unicodeScalars.contains { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }, "English is left in Mode B: \(modeB)")

        let toA = try W08R.gikh(["to-english", "b", "-o", "back", "--lexicon", "lex"], in: work)
        #expect(toA.status == 0, "to-english: \(toA)")
        let back = (try? T0189.bytes(work.appending(path: "back/main.swift"))) ?? []
        #expect(back == Array(source.utf8), "A→B→A is not byte-exact: \(String(decoding: back, as: UTF8.self).debugDescription)")
    }

    /// `to-yiddish` with the project dictionary `text`; standard error, and the dictionary's path.
    static func projectRun(_ english: String) throws -> (result: W08R.ProcessResult, file: String) {
        let work = try T0189.work("project")
        defer { try? FileManager.default.removeItem(at: work) }
        try T0189.writeLexicon(in: work, suggested: Self.suggested)
        try T0189.write("let count = 1\n", work.appending(path: "a/main.swift"))
        // The entry's `-` is on line 3.
        let dictionary = "format: 1\nnames:\n  - namespace: Main\n    english: \(english)\n    yiddish: \(Self.takeover)\n"
        let file = work.appending(path: "p").appending(path: ProjectDictionary.fileName)
        try T0189.write(dictionary, file)
        let result = try W08R.gikh(
            ["to-yiddish", "a", "-o", "b", "--lexicon", "lex", "--project", "p", "--module", "Main"], in: work)
        return (result, file.path)
    }

    @Test func aNameWrittenLikeACompoundEntryIsReported() throws {
        // The project's dictionary gives the declaration `overTake` the name איבער־נעמען, which is
        // how the entry `takeover` is written: read back, the name is `takeover`.
        let clash = try Self.projectRun("overTake")
        #expect(
            T0189.names(clash.result.standardError + clash.result.standardOutput, file: clash.file, line: 3),
            "the entry on line 3 of the project dictionary is not reported: \(clash.result)")
        // The declaration `takeover` itself has that name by right: nothing to report.
        let own = try Self.projectRun("takeover")
        #expect(own.result.status == 0, "\(own.result)")
        #expect(
            !T0189.names(own.result.standardError + own.result.standardOutput, file: own.file, line: 3),
            "the name of `takeover` itself is reported: \(own.result)")
    }

    // MARK: `fallthrough` in the real lexicon

    @Test func fallthroughIsTheCompoundInTheLexiconAndTheKeywordTable() throws {
        let entries = try T0189.realLexicon().entries(english: "fallthrough")
        #expect(entries.count == 1)
        if let entry = entries.first {
            expectScalars(entry.yiddish, Self.fallthroughWord, "the lexicon's word for fallthrough")
            #expect(entry.keyword)
        }
        expectScalars(
            KeywordTable.compiled.yiddish(forEnglish: "fallthrough") ?? "", Self.fallthroughWord,
            "the compiled keyword table's word for fallthrough")
        #expect(KeywordTable.compiled.english(forYiddish: Self.fallthroughWord) == "fallthrough")
        let generated = try KeywordTable.generate(from: try T0189.realLexicon()).table
        expectScalars(
            generated.yiddish(forEnglish: "fallthrough") ?? "", Self.fallthroughWord,
            "the generated keyword table's word for fallthrough")
    }

    @Test func aProgramWithFallthroughRoundTripsAndRuns() throws {
        let program = T0189.Program(
            name: "fallthrough",
            source: """
                var text = ""
                for number in 1...3 {
                    switch number {
                    case 1:
                        text += "one "
                        fallthrough
                    case 2:
                        text += "two "
                    default:
                        text += "more "
                    }
                }
                print(text)

                """,
            prints: "one two two more \n")
        let modeB = try #require(try T0189.expectRoundTrips(program))
        #expect(
            T0189.contains(T0189.bare(modeB), "        " + Self.fallthroughWord + "\n"),
            "Mode B does not write fallthrough as the compound: \(T0189.bare(modeB).debugDescription)")
        #expect(!T0189.contains(modeB, "fallthrough"))
    }

    // MARK: Controls (pass on 9d82ac23)

    /// A maqaf joins two words of one entry and does nothing else: at the start, at the end or
    /// doubled it is refused, and each word of a compound keeps the final-form rule.
    @Test(arguments: [
        "\u{05BE}איבער", "איבער\u{05BE}", "איבער\u{05BE}\u{05BE}נעמען", "\u{05BE}", "מנינ\u{05BE}איבער",
    ])
    func control_aMalformedCompoundIsRefused(yiddish: String) throws {
        let result = try T0189.check(suggested: Self.words + [T0189.entry("\"\(yiddish)\"", "takeover")])
        #expect(result.status == 1, "\(result)")
        #expect(T0189.names(result.standardOutput + result.standardError, file: "suggested.yaml", line: 8), "\(result)")
    }

    /// The real lexicon passes its own check, before the change and after it.
    @Test func control_theRealLexiconPassesTheCheck() throws {
        let result = try W08R.gikh(["lexicon", "--check", T0189.realLexiconDirectory.path], in: T0189.repository)
        #expect(result.status == 0, "\(result)")
    }

    /// The program of `aProgramWithFallthroughRoundTripsAndRuns` without `fallthrough`: what that
    /// test asks of the commands holds today for a program whose keywords are single words.
    @Test func control_theSameProgramWithoutFallthroughRoundTripsAndRuns() throws {
        let program = T0189.Program(
            name: "no-fallthrough",
            source: """
                var text = ""
                for number in 1...3 {
                    switch number {
                    case 1:
                        text += "one "
                    case 2:
                        text += "two "
                    default:
                        text += "more "
                    }
                }
                print(text)

                """,
            prints: "one two more \n")
        try T0189.expectRoundTrips(program)
    }
}
