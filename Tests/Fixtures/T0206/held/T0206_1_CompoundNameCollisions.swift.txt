// Task 0206, D-0158 item 3 (review F1, high): a name written like a compound lexicon entry never
// silently becomes that entry. English to Yiddish does not write two different English names as
// one Yiddish name: the colliding own name stays English with a warning, as a name that would be
// written like a keyword's compound already does; the collision is said on the first run, for
// local names and for global ones.
//
// The fixture lexicon: `over` איבער, `take` נעמען, `count` מנין, `last` לעצט and the compound
// `takeover` איבער־נעמען, which is written exactly as the name `overTake` would be. The review's
// program (`let takeover = 2`, and in a function `let overTake = 1; print(takeover, overTake)`)
// prints `2 1` in English and printed `1 1` when compiled from Mode B.
//
// Measured on b4c200c2 (evidence/W09/0206-red-run.log): the tests named `control_…` pass, every
// other test fails. `control_yiddishToEnglishReadsACompoundOfThreeWords` kills the review's mutant
// m09 (the commands hide it: A→B adds a project dictionary entry when a name does not read back).

import Foundation
import GikhCore
import Testing

@Suite struct T0206_1_CompoundNameCollisions {

    static let over = "איבער"
    static let take = "נעמען"
    static let count = "מנין"
    static let last = "לעצט"
    static let show = "שאגל"
    static let box = "קעסטל"

    static func j(_ parts: String...) -> String { parts.joined(separator: T0189.maqaf) }

    enum Vocabulary: Sendable {
        /// `takeover` is איבער־נעמען.
        case two
        /// `handover` is לעצט־איבער־נעמען; no entry of two words.
        case three
        /// `takeover` is written with a recorded two-letter variant of the word of `over`: the
        /// compound and the name meet only in the spelling `gikh fmt` gives them.
        case variant
    }

    /// The suggested tier of a vocabulary, and the compound as Mode B writes it.
    static func vocabulary(_ kind: Vocabulary) throws -> (suggested: [String], compound: String) {
        var overWord = over
        var entry = T0189.entry(j(over, take), "takeover")
        var written = j(over, take)
        switch kind {
        case .two: break
        case .three:
            entry = T0189.entry(j(last, over, take), "handover")
            written = j(last, over, take)
        case .variant:
            let row = try T0206.digraphRow()
            overWord = row.official
            entry = T0189.entry(j(row.variant, take), "takeover")
            written = j(row.official, take)
        }
        let words = [
            T0189.entry(overWord, "over"), T0189.entry(take, "take"), T0189.entry(count, "count"),
            T0189.entry(last, "last"), T0189.entry(show, "show"), T0189.entry(box, "box"),
            T0189.entry(try T0206.printWord(), "print"),
        ]
        return (words + [entry], written)
    }

    /// One English program in which the own name `own` would be written like the compound entry
    /// (or holds it). `harmless` is a name of the same shape that collides with nothing.
    struct Case: Sendable, CustomTestStringConvertible {
        var name: String
        var vocabulary: Vocabulary = .two
        var source: String
        var prints: String
        var own: String = "overTake"
        var harmless: String = "overCount"
        /// Both names are declared in one scope: the own name must stay English there.
        var oneScope: Bool = true
        /// Only local names take part: the program is also converted without `--project`.
        var localOnly: Bool = false
        var testDescription: String { name }
    }

    static let cases: [Case] = [
        // The review's program.
        Case(
            name: "a local name and a global one",
            source: """
                let takeover = 2
                func show() {
                    let overTake = 1
                    print(takeover, overTake)
                }
                show()

                """,
            prints: "2 1\n"),
        Case(
            name: "two local names of one function",
            source: """
                func show() {
                    let takeover = 2
                    let overTake = 1
                    print(takeover, overTake)
                }
                show()

                """,
            prints: "2 1\n", localOnly: true),
        Case(
            name: "two global names",
            source: """
                let overTake = 1
                let takeover = 2
                print(takeover, overTake)

                """,
            prints: "2 1\n"),
        Case(
            name: "two argument labels of one function",
            source: """
                func show(overTake: Int, takeover: Int) {
                    print(takeover, overTake)
                }
                show(overTake: 1, takeover: 2)

                """,
            prints: "2 1\n"),
        Case(
            name: "two members of one type",
            source: """
                struct Box {
                    var takeover = 2
                    var overTake = 1
                }
                let box = Box()
                print(box.takeover, box.overTake)

                """,
            prints: "2 1\n"),
        Case(
            name: "local names of two functions",
            source: """
                func show() -> Int {
                    let overTake = 1
                    return overTake
                }
                func count() -> Int {
                    let takeover = 2
                    return takeover
                }
                print(count(), show())

                """,
            prints: "2 1\n", oneScope: false),
        Case(
            name: "a local name alone",
            source: """
                func show() {
                    let overTake = 1
                    print(overTake)
                }
                show()

                """,
            prints: "1\n", oneScope: false, localOnly: true),
        Case(
            name: "the compound inside a longer name",
            source: """
                let countTakeover = 2
                func show() {
                    let countOverTake = 1
                    print(countTakeover, countOverTake)
                }
                show()

                """,
            prints: "2 1\n", own: "countOverTake", harmless: "countOverLast", oneScope: false),
        Case(
            name: "a compound of three words",
            vocabulary: .three,
            source: """
                let handover = 2
                func show() {
                    let lastOverTake = 1
                    print(handover, lastOverTake)
                }
                show()

                """,
            prints: "2 1\n", own: "lastOverTake", harmless: "lastOverCount"),
        Case(
            name: "a compound written with a variant spelling",
            vocabulary: .variant,
            source: """
                let takeover = 2
                func show() {
                    let overTake = 1
                    print(takeover, overTake)
                }
                show()

                """,
            prints: "2 1\n"),
    ]

    /// What the commands did with one program.
    struct Outcome {
        var first: W08R.ProcessResult
        /// The Mode B file after the first run, nil if none was written.
        var modeB: [UInt8]?
        /// The same after a second, identical run into another directory.
        var modeBAgain: [UInt8]?
        var toEnglish: W08R.ProcessResult
        var back: [UInt8]
        var verify: W08R.ProcessResult
        var englishPrints: String
        var modeBPrints: String?
    }

    /// `to-yiddish` of `source` with the fixture lexicon (and, with `project`, a project directory
    /// that holds no dictionary yet), `to-english` of the result with the same options, `to-yiddish`
    /// once more, `verify`, and both programs built and run.
    static func run(_ c: Case, source: String, project: Bool, building: Bool = true) throws -> Outcome {
        let work = try T0206.work("collision")
        defer { try? FileManager.default.removeItem(at: work) }
        let vocabulary = try vocabulary(c.vocabulary)
        try T0189.writeLexicon(in: work, suggested: vocabulary.suggested)
        try T0189.write(source, work.appending(path: "a/main.swift"))
        try FileManager.default.createDirectory(at: work.appending(path: "p"), withIntermediateDirectories: true)
        let options = ["--lexicon", "lex"] + (project ? ["--project", "p", "--module", "Main"] : [])

        let first = try W08R.gikh(["to-yiddish", "a", "-o", "b"] + options, in: work)
        let modeB = try? T0189.bytes(work.appending(path: "b/main.gikh"))
        let toEnglish = try W08R.gikh(["to-english", "b", "-o", "back"] + options, in: work)
        let back = (try? T0189.bytes(work.appending(path: "back/main.swift"))) ?? []
        _ = try W08R.gikh(["to-yiddish", "a", "-o", "b2"] + options, in: work)
        let modeBAgain = try? T0189.bytes(work.appending(path: "b2/main.gikh"))
        let verify = try W08R.gikh(["verify", "b"], in: work)
        var englishPrints = ""
        var modeBPrints: String?
        if building {
            englishPrints = try T0189.englishPrints(source, in: work)
            if modeB != nil { modeBPrints = try T0189.gikhPrints("b", in: work, c.name) }
        }
        return Outcome(
            first: first, modeB: modeB, modeBAgain: modeBAgain, toEnglish: toEnglish, back: back, verify: verify,
            englishPrints: englishPrints, modeBPrints: modeBPrints)
    }

    /// The round trip and the two programs: what holds for a program without such a name today.
    static func expectTheProgramIsKept(
        _ c: Case, source: String, _ got: Outcome, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        #expect(got.modeB != nil, "\(c.name): to-yiddish wrote no file: \(got.first)", sourceLocation: sourceLocation)
        #expect(got.toEnglish.status == 0, "\(c.name): to-english: \(got.toEnglish)", sourceLocation: sourceLocation)
        #expect(
            got.back == Array(source.utf8),
            "\(c.name): A→B→A is not byte-exact: \(String(decoding: got.back, as: UTF8.self).debugDescription)",
            sourceLocation: sourceLocation)
        #expect(got.verify.status == 0, "\(c.name): verify: \(got.verify)", sourceLocation: sourceLocation)
        #expect(
            T0189.same(got.englishPrints, c.prints), "\(c.name): the English program prints \(got.englishPrints.debugDescription)",
            sourceLocation: sourceLocation)
        #expect(
            got.modeBPrints.map { T0189.same($0, c.prints) } ?? false,
            "\(c.name): the program compiled from Mode B prints \(String(describing: got.modeBPrints))",
            sourceLocation: sourceLocation)
    }

    // MARK: The program is the same program

    /// With a project directory (the first run: it holds no dictionary yet): A→B→A gives the
    /// English file back byte for byte, `verify` finds nothing, and the English program and the
    /// program compiled from Mode B print the same.
    @Test(arguments: cases)
    func theProgramComesBackAndPrintsTheSame(c: Case) throws {
        let got = try Self.run(c, source: c.source, project: true)
        Self.expectTheProgramIsKept(c, source: c.source, got)
    }

    /// The same without `--project`, for the programs that declare local names only.
    @Test(arguments: cases.filter(\.localOnly))
    func theProgramComesBackAndPrintsTheSameWithoutAProject(c: Case) throws {
        let got = try Self.run(c, source: c.source, project: false)
        Self.expectTheProgramIsKept(c, source: c.source, got)
    }

    // MARK: It is said, on the first run

    /// The first `to-yiddish` run says it: a line that starts with the English file, the line and
    /// the column of the own name's declaration and holds the name. (As for a keyword's compound,
    /// `a/main.swift:3:9: warning: "byCases" would be written …`; the wording is not pinned.)
    @Test(arguments: cases)
    func theCollisionIsSaidOnTheFirstRun(c: Case) throws {
        for project in c.localOnly ? [true, false] : [true] {
            let got = try Self.run(c, source: c.source, project: project, building: false)
            let place = try #require(T0206.places(of: c.own, in: c.source).first)
            let said = T0189.lines(
                got.first.standardError + got.first.standardOutput, at: "a/main.swift", line: place.line, column: place.column
            ).contains { T0189.contains($0, c.own) }
            #expect(said, "\(c.name), project \(project): no line at \(place.line):\(place.column) names \(c.own): \(got.first)")
        }
    }

    // MARK: The own name stays English

    /// Where both names stand in one scope, Mode B keeps the own name in English letters and writes
    /// the entry's name as the compound; a second run writes the same bytes.
    @Test(arguments: cases.filter(\.oneScope))
    func theCollidingOwnNameStaysEnglish(c: Case) throws {
        for project in c.localOnly ? [true, false] : [true] {
            let got = try Self.run(c, source: c.source, project: project, building: false)
            let bytes = try #require(got.modeB, "\(c.name): to-yiddish wrote no file: \(got.first)")
            let modeB = T0189.bare(String(decoding: bytes, as: UTF8.self))
            #expect(T0189.contains(modeB, c.own), "\(c.name), project \(project): \(c.own) is not in Mode B: \(modeB.debugDescription)")
            let compound = try Self.vocabulary(c.vocabulary).compound
            #expect(
                T0206.places(of: compound, in: modeB).count == T0206.places(of: Self.entryName(c), in: c.source).count,
                "\(c.name), project \(project): the entry's name is not written as the compound wherever it stands: \(modeB.debugDescription)")
            #expect(got.modeBAgain == bytes, "\(c.name), project \(project): a second run writes another file")
        }
    }

    /// The English name of the vocabulary's compound entry.
    static func entryName(_ c: Case) -> String { c.vocabulary == .three ? "handover" : "takeover" }

    // MARK: Controls (pass on b4c200c2)

    /// Each program with a name of the same shape that collides with nothing: everything asked
    /// above of the commands and the programs holds today, and no name stays English because of a
    /// compound.
    @Test(arguments: cases)
    func control_theSameProgramWithAnotherNameRoundTripsAndRuns(c: Case) throws {
        let source = T0206.replacing(c.own, with: c.harmless, in: c.source)
        try #require(!T0189.contains(source, c.own))
        for project in c.localOnly ? [true, false] : [true] {
            let got = try Self.run(c, source: source, project: project, building: project)
            if project {
                Self.expectTheProgramIsKept(c, source: source, got)
            } else {
                #expect(got.back == Array(source.utf8), "\(c.name): A→B→A without a project is not byte-exact")
            }
            let modeB = T0189.bare(String(decoding: got.modeB ?? [], as: UTF8.self))
            #expect(!T0189.contains(modeB, c.harmless), "\(c.name): \(c.harmless) stays English: \(modeB.debugDescription)")
            #expect(T0206.lines(got.first.standardError, holding: c.harmless).isEmpty, "\(c.name): \(got.first)")
            #expect(got.modeBAgain == got.modeB, "\(c.name): a second run writes another file")
        }
    }

    /// The entry's own name alone is no collision: nothing is said about it and nothing stays
    /// English.
    @Test func control_theEntrysOwnNameIsWrittenAsTheCompoundAndNotReported() throws {
        let c = Case(
            name: "the entry's name alone",
            source: """
                func show() {
                    let takeover = 2
                    print(takeover)
                }
                show()

                """,
            prints: "2\n", localOnly: true)
        let got = try Self.run(c, source: c.source, project: true)
        Self.expectTheProgramIsKept(c, source: c.source, got)
        let modeB = T0189.bare(String(decoding: got.modeB ?? [], as: UTF8.self))
        #expect(!T0189.contains(modeB, "takeover"))
        #expect(T0206.places(of: Self.j(Self.over, Self.take), in: modeB).count == 2)
        #expect(T0206.lines(got.first.standardError, holding: "takeover").isEmpty, "\(got.first)")
    }

    /// Yiddish to English joins a compound of any number of words, the longest entry first
    /// (D-0144 item 2; the review's mutant m09 joined two words only).
    @Test func control_yiddishToEnglishReadsACompoundOfThreeWords() throws {
        let handover = Self.j(Self.last, Self.over, Self.take)
        let words = [
            T0189.entry(Self.over, "over"), T0189.entry(Self.take, "take"), T0189.entry(Self.count, "count"),
            T0189.entry(Self.last, "last"),
        ]
        // Three words, and no entry of two.
        let three = NameConverter(lexicon: try T0189.loadLexicon(suggested: words + [T0189.entry(handover, "handover")]))
        let cases: [(yiddish: String, english: String)] = [
            (handover, "handover"),
            (T0189.gershayim + handover, "Handover"),
            (Self.j(Self.count, handover), "countHandover"),
            (Self.j(handover, Self.count), "handoverCount"),
            (Self.j(handover, handover), "handoverHandover"),
            (Self.j(Self.over, Self.take), "overTake"),
            (Self.j(Self.last, Self.over), "lastOver"),
            ("_" + handover, "_handover"),
        ]
        for c in cases {
            let got = three.toEnglish(c.yiddish)
            expectScalars(got.text, c.english, "toEnglish of the name of \(c.english)")
            #expect(got.issues.isEmpty, "toEnglish of the name of \(c.english): \(got.issues)")
        }
        expectScalars(three.toYiddish("handover").text, handover, "toYiddish(handover)")
        expectScalars(three.toYiddish("countHandover").text, Self.j(Self.count, handover), "toYiddish(countHandover)")

        // With an entry of two words inside it, the longer entry is still read first.
        let both = NameConverter(
            lexicon: try T0189.loadLexicon(
                suggested: words + [T0189.entry(Self.j(Self.over, Self.take), "takeover"), T0189.entry(handover, "handover")]))
        expectScalars(both.toEnglish(handover).text, "handover", "the longest entry first")
        expectScalars(both.toEnglish(Self.j(Self.over, Self.take)).text, "takeover", "the entry of two words")
        expectScalars(both.toEnglish(Self.j(Self.count, Self.over, Self.take)).text, "countTakeover", "two words after another word")
        expectScalars(both.toEnglish(Self.j(Self.count, handover, Self.over, Self.take)).text, "countHandoverTakeover", "both entries in one name")
    }

    /// The fixture words are free, the vocabularies pass the lexicon check, and the variant
    /// vocabulary is what its comment says.
    @Test func control_theVocabulariesAreSound() throws {
        for word in [Self.over, Self.take, Self.count, Self.last, Self.show, Self.box] {
            #expect(!T0206.isKeywordWord(word), "\(word) is a keyword")
            #expect(SpellingTable.compiled.official(forVariant: word) == nil, "\(word) is a recorded variant")
        }
        for kind in [Vocabulary.two, .three, .variant] {
            let result = try T0189.check(suggested: try Self.vocabulary(kind).suggested)
            #expect(result.status == 0, "\(kind): \(result)")
        }
        let row = try T0206.digraphRow()
        #expect(!T0189.same(row.variant, row.official))
        expectScalars(SpellingTable.compiled.official(forVariant: row.variant) ?? "", row.official, "the variant's official spelling")
    }
}
